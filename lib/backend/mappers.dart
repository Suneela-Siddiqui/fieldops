import '../models/app_notification.dart';
import '../models/billing.dart';
import '../models/service_request.dart';

/// Turns database rows into the models the screens use. The nested shape
/// matches [requestColumns].
const requestColumns = '*, customers(name), equipment(*), contacts(*), technicians(short_name), '
    'request_parts(*), request_checks(item_id), attachments(*), activity(*), invoices(*, invoice_lines(*))';

typedef Row = Map<String, dynamic>;

const _statuses = {
  'new': RequestStatus.newRequest,
  'assigned': RequestStatus.assigned,
  'in_progress': RequestStatus.onSite,
  'parts_hold': RequestStatus.partsHold,
  'resolved': RequestStatus.resolved,
  'cancelled': RequestStatus.cancelled,
};

const _activityKinds = {
  'created': ActivityKind.created,
  'escalated': ActivityKind.escalated,
  'note': ActivityKind.note,
  'assigned': ActivityKind.assigned,
  'status_change': ActivityKind.statusChange,
};

const outcomeCodes = {
  VisitOutcome.fixed: 'fixed',
  VisitOutcome.needsParts: 'needs_parts',
  VisitOutcome.notAFault: 'not_a_fault',
};

DateTime? _time(Object? value) => value == null ? null : DateTime.parse(value as String).toLocal();

List<Row> _rows(Object? value) => (value as List? ?? const []).cast<Row>();

/// [checklist] holds every checklist item by id, and [photoUrls] a link for
/// each photo by storage path.
ServiceRequest requestFromRow(Row row,
    {required Map<int, (RequestCategory, String)> checklist,
    required DateTime now,
    Map<String, String> photoUrls = const {}}) {
  final created = _time(row['created_at'])!;
  final contact = contactFromRow(row['contacts'] as Row);
  final status = _statuses[row['status']]!;
  final activity = _rows(row['activity'])..sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
  final attachments = _rows(row['attachments'])
    ..sort((a, b) => (a['created_at'] as String).compareTo(b['created_at'] as String));
  final parts = _rows(row['request_parts'])..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

  return ServiceRequest(
    id: row['id'] as String,
    title: row['title'] as String,
    description: row['description'] as String,
    category: RequestCategory.values.byName(row['category'] as String),
    equipment: equipmentFromRow(row['equipment'] as Row),
    customer: (row['customers'] as Row)['name'] as String,
    site: row['site'] as String,
    contact: contact,
    priority: Priority.values.byName(row['priority'] as String),
    status: status,
    technician: (row['technicians'] as Row?)?['short_name'] as String?,
    raised: raisedLabel(created, now),
    raisedFull: 'Raised ${_fullDate(created)} by ${contact.name}',
    slaDue: _time(row['sla_due']),
    scheduledFor: _time(row['scheduled_for']),
    startedAt: _time(row['started_at']),
    diagnosis: row['diagnosis'] as String?,
    outcome: outcomeCodes.entries.where((e) => e.value == row['outcome']).firstOrNull?.key,
    workSummary: row['work_summary'] as String?,
    signedOffBy: row['signed_off_by'] as String?,
    checksDone: {
      for (final c in _rows(row['request_checks'])) checklist[c['item_id']]?.$2 ?? '',
    }..remove(''),
    parts: [for (final p in parts) PartUsed(p['name'] as String, p['quantity'] as int, id: p['id'] as String)],
    attachments: [
      for (final a in attachments)
        Attachment(a['file_name'] as String, a['caption'] as String, url: photoUrls[a['storage_path']]),
    ],
    activity: [
      for (final a in activity)
        Activity(
          _activityKinds[a['kind']]!,
          a['title'] as String,
          a['body'] as String,
          formatDeadline(_time(a['created_at'])!, now),
        ),
      if (status == RequestStatus.newRequest)
        const Activity(ActivityKind.waiting, 'Awaiting assignment', 'Dispatch is choosing an engineer.', 'Now'),
    ],
  );
}

/// The invoice on [row], or null while the request is unresolved or the
/// person may not see billing.
Invoice? invoiceFromRow(Row row, ServiceRequest request) {
  // One invoice per request, so the API returns an object rather than a list.
  final invoice = row['invoices'] as Row?;
  if (invoice == null) return null;
  final lines = _rows(invoice['invoice_lines'])..sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
  return Invoice(
    request: request,
    id: invoice['id'] as String,
    payment: InvoicePayment(
      reference: invoice['payment_reference'] as String,
      reportedAt: _time(invoice['payment_reported_at']),
      paidAt: _time(invoice['paid_at']),
      problem: invoice['payment_problem'] as String,
    ),
    lines: [
      for (final l in lines)
        InvoiceLine(l['label'] as String, (l['quantity'] as num).toDouble(), (l['unit_price'] as num).toDouble()),
    ],
    vat: (invoice['vat'] as num).toDouble(),
  );
}

PaymentDetails paymentDetailsFromRow(Row row) => PaymentDetails(
      accountName: row['account_name'] as String,
      bankName: row['bank_name'] as String,
      accountNumber: row['account_number'] as String,
      instructions: row['instructions'] as String,
    );

Contact contactFromRow(Row row) => Contact(
      row['name'] as String,
      (row['job_title'] as String).isEmpty ? Contact.noTitle : row['job_title'] as String,
      row['phone'] as String,
      row['email'] as String,
      id: row['id'] as String,
      hasLogin: row['profile_id'] != null,
    );

AppNotification notificationFromRow(Row row, DateTime now) {
  final visit = _time(row['visit_at']);
  final body = row['body'] as String;
  return AppNotification(
    id: row['id'] as int,
    requestId: row['request_id'] as String,
    aboutInvoice: row['about_invoice'] as bool,
    title: row['title'] as String,
    body: visit == null ? body : '${formatDeadline(visit, now)} · $body',
    when: formatDeadline(_time(row['created_at'])!, now),
    read: row['read_at'] != null,
  );
}

Customer customerFromRow(Row row) => Customer(
      row['id'] as String,
      row['name'] as String,
      // In the order requests pick one.
      [for (final c in _rows(row['contacts'])..sort((a, b) => _name(a).compareTo(_name(b)))) contactFromRow(c)],
    );

String _name(Row row) => row['name'] as String;

Equipment equipmentFromRow(Row row) => Equipment(
      id: row['id'] as String,
      tag: row['tag'] as String,
      name: row['name'] as String,
      serial: row['serial'] as String,
      details: {for (final e in (row['details'] as Map).entries) '${e.key}': '${e.value}'},
    );

Technician technicianFromRow(Row row) => Technician(
      id: row['id'] as String,
      name: row['name'] as String,
      shortName: row['short_name'] as String,
      note: row['availability_note'] as String,
      skills: (row['skills'] as List).cast<String>(),
      phone: row['phone'] as String,
      engineerId: row['engineer_id'] as String,
      email: (row['technician_logins'] as Row?)?['email'] as String? ?? '',
      hasLogin: row['profile_id'] != null,
    );

/// "raised 08:12", "raised yesterday" or "4 days ago".
String raisedLabel(DateTime t, DateTime now) {
  final days = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(t.year, t.month, t.day)).inDays;
  return switch (days) {
    <= 0 => 'raised ${formatTime(t)}',
    1 => 'raised yesterday',
    _ => '$days days ago',
  };
}

String _fullDate(DateTime t) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${t.day} ${months[t.month - 1]} ${t.year}, ${formatTime(t)}';
}
