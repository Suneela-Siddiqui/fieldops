import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Where a request is in its life, from the customer's first report to a
/// signed-off job.
enum RequestStatus { newRequest, assigned, onSite, partsHold, resolved, cancelled }

extension RequestStatusX on RequestStatus {
  String get label => switch (this) {
        RequestStatus.newRequest => 'New',
        RequestStatus.assigned => 'Assigned',
        RequestStatus.onSite => 'In progress',
        RequestStatus.partsHold => 'Parts hold',
        RequestStatus.resolved => 'Resolved',
        RequestStatus.cancelled => 'Cancelled',
      };

  /// Text color of the status pill.
  Color get foreground => switch (this) {
        RequestStatus.newRequest => AppTheme.accentHover,
        RequestStatus.assigned => AppTheme.textBody,
        RequestStatus.onSite => AppTheme.warning,
        RequestStatus.partsHold => AppTheme.danger,
        RequestStatus.resolved => AppTheme.success,
        RequestStatus.cancelled => AppTheme.textSecondary,
      };

  /// Fill color of the status pill.
  Color get background => switch (this) {
        RequestStatus.newRequest => AppTheme.accentTint,
        RequestStatus.assigned => AppTheme.surfaceSelected,
        RequestStatus.onSite => AppTheme.warningTint,
        RequestStatus.partsHold => AppTheme.dangerTint,
        RequestStatus.resolved => AppTheme.successTint,
        RequestStatus.cancelled => AppTheme.surfaceSelected,
      };

  bool get isOpen => this != RequestStatus.resolved && this != RequestStatus.cancelled;
}

/// How a technician's visit ended (PRACFIELD-47).
enum VisitOutcome { fixed, needsParts, notAFault }

extension VisitOutcomeX on VisitOutcome {
  String get label => switch (this) {
        VisitOutcome.fixed => 'Fixed on this visit',
        VisitOutcome.needsParts => 'Needs parts — return visit',
        VisitOutcome.notAFault => 'Not a fault — advised customer',
      };

  /// The customer signs for work done; a parts hold needs no signature yet.
  bool get needsSignature => this != VisitOutcome.needsParts;
}

enum Priority { urgent, high, normal, low }

extension PriorityX on Priority {
  String get label => switch (this) {
        Priority.urgent => 'Urgent',
        Priority.high => 'High',
        Priority.normal => 'Normal',
        Priority.low => 'Low',
      };

  Color get color => switch (this) {
        Priority.urgent => AppTheme.danger,
        Priority.high => AppTheme.warning,
        Priority.normal => AppTheme.textBody,
        Priority.low => AppTheme.textSecondary,
      };

  /// Response time the customer is promised for each priority.
  Duration get slaWindow => switch (this) {
        Priority.urgent => const Duration(hours: 4),
        Priority.high => const Duration(hours: 8),
        Priority.normal => const Duration(hours: 24),
        Priority.low => const Duration(hours: 72),
      };
}

enum RequestCategory { hvac, plumbing, electrical }

extension RequestCategoryX on RequestCategory {
  String get label => switch (this) {
        RequestCategory.hvac => 'HVAC',
        RequestCategory.plumbing => 'Plumbing',
        RequestCategory.electrical => 'Electrical',
      };

  /// Service checklist for this kind of job (PRACFIELD-27).
  List<ChecklistItem> get checklist => switch (this) {
        RequestCategory.hvac => const [
            ChecklistItem('Isolate power to the unit'),
            ChecklistItem('Check refrigerant pressures'),
            ChecklistItem('Inspect and clean filters', required: false),
            ChecklistItem('Test thermostat response'),
            ChecklistItem('Confirm normal operation with the customer'),
          ],
        RequestCategory.plumbing => const [
            ChecklistItem('Isolate the water supply'),
            ChecklistItem('Check joints and valves for leaks'),
            ChecklistItem('Test system pressure'),
            ChecklistItem('Clean up the work area', required: false),
            ChecklistItem('Confirm normal operation with the customer'),
          ],
        RequestCategory.electrical => const [
            ChecklistItem('Isolate and lock off the circuit'),
            ChecklistItem('Prove the circuit is dead'),
            ChecklistItem('Inspect wiring and terminals'),
            ChecklistItem('Test breaker / RCD operation', required: false),
            ChecklistItem('Confirm normal operation with the customer'),
          ],
      };

  IconData get icon => switch (this) {
        RequestCategory.hvac => Icons.ac_unit,
        RequestCategory.plumbing => Icons.water_drop_outlined,
        RequestCategory.electrical => Icons.bolt_outlined,
      };
}

/// How close a request is to breaching its SLA (PRACFIELD-22).
enum SlaState {
  onTrack,
  atRisk,
  overdue;

  /// Requests due within this window are highlighted as at risk.
  static const atRiskWindow = Duration(hours: 4);

  Color get foreground => switch (this) {
        SlaState.onTrack => AppTheme.textBody,
        SlaState.atRisk => AppTheme.warning,
        SlaState.overdue => AppTheme.danger,
      };

  Color get background => switch (this) {
        SlaState.onTrack => AppTheme.surfaceSelected,
        SlaState.atRisk => AppTheme.warningTint,
        SlaState.overdue => AppTheme.dangerTint,
      };
}

/// "2h 14m", "45m", "3d 4h".
String formatDuration(Duration d) {
  final m = d.inMinutes.abs();
  if (m >= 24 * 60) return '${m ~/ (24 * 60)}d ${(m % (24 * 60)) ~/ 60}h';
  if (m >= 60) return '${m ~/ 60}h ${m % 60}m';
  return '${m}m';
}

/// "09:05".
String formatTime(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// "Today 14:26", "Tomorrow 09:00" or "24 Sep 14:26".
String formatDeadline(DateTime t, DateTime now) {
  final time = formatTime(t);
  final days = DateTime(t.year, t.month, t.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (days == 0) return 'Today $time';
  if (days == 1) return 'Tomorrow $time';
  if (days == -1) return 'Yesterday $time';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${t.day} ${months[t.month - 1]} $time';
}

/// The color of the dot on an activity timeline entry.
enum ActivityKind { created, escalated, note, assigned, statusChange, waiting }

extension ActivityKindX on ActivityKind {
  Color get dot => switch (this) {
        ActivityKind.created => AppTheme.accent,
        ActivityKind.escalated => AppTheme.warning,
        ActivityKind.note => AppTheme.textMuted,
        ActivityKind.assigned => AppTheme.accent,
        ActivityKind.statusChange => AppTheme.success,
        ActivityKind.waiting => AppTheme.borderInput,
      };
}

class ChecklistItem {
  final String label;

  /// Required items must be ticked before the job can be resolved.
  final bool required;

  const ChecklistItem(this.label, {this.required = true});
}

/// A part fitted during the job (PRACFIELD-28).
class PartUsed {
  final String name;
  final int quantity;

  /// The backend's id; empty in the demo.
  final String id;

  const PartUsed(this.name, this.quantity, {this.id = ''});
}

class Activity {
  final ActivityKind kind;
  final String title;
  final String body;
  final String when;

  const Activity(this.kind, this.title, this.body, this.when);
}

class Attachment {
  final String fileName;
  final String caption;

  /// A temporary link to the image; null in the demo.
  final String? url;

  const Attachment(this.fileName, this.caption, {this.url});
}

class Technician {
  /// The backend's id; empty in the demo.
  final String id;
  final String name;
  final String shortName;
  final String note;
  final List<String> skills;
  final String phone;

  /// "ENG-2214", and the email they sign in with. Only dispatch sees the email.
  final String engineerId;
  final String email;

  /// False until they create their account.
  final bool hasLogin;

  const Technician({
    this.id = '',
    required this.name,
    required this.shortName,
    required this.note,
    this.skills = const [],
    this.phone = '',
    this.engineerId = '',
    this.email = '',
    this.hasLogin = true,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.length == 1
        ? parts.first.substring(0, 1).toUpperCase()
        : (parts.first[0] + parts.last[0]).toUpperCase();
  }

  /// The demo's engineers. Screens use `AppState.technicians`.
  static const roster = [
    Technician(
      id: 'demo-1',
      engineerId: 'ENG-2214',
      name: 'Joseph Okafor',
      shortName: 'J. Okafor',
      note: 'HVAC certified · 3.2 km away · free 13:00',
      skills: ['HVAC', 'Plumbing', 'Boilers'],
      phone: '+44 7700 900145',
    ),
    Technician(
      id: 'demo-2',
      engineerId: 'ENG-2215',
      name: 'Sara Hartley',
      shortName: 'S. Hartley',
      note: 'HVAC certified · 8.7 km away · free 15:30',
      skills: ['HVAC', 'Refrigeration'],
      phone: '+44 7700 900162',
    ),
    Technician(
      id: 'demo-3',
      engineerId: 'ENG-2216',
      name: 'Marco Vella',
      shortName: 'M. Vella',
      note: 'Rooftop access trained · free tomorrow',
      skills: ['Electrical', 'Doors & shutters', 'Rooftop access'],
      phone: '+44 7700 900187',
    ),
  ];
}

class Equipment {
  /// The backend's id; empty in the demo.
  final String id;
  final String tag;
  final String name;
  final String serial;
  final Map<String, String> details;

  const Equipment({
    this.id = '',
    required this.tag,
    required this.name,
    this.serial = '',
    this.details = const {},
  });
}

class Contact {
  final String name;
  final String role;
  final String phone;
  final String email;

  /// The backend's id, and whether this person has an account.
  final String id;
  final bool hasLogin;

  /// The [role] shown for someone without a job title.
  static const noTitle = 'Customer';

  const Contact(this.name, this.role, this.phone, this.email, {this.id = '', this.hasLogin = true});
}

/// A customer company and the people who work there (PRACFIELD-78).
class Customer {
  final String id;
  final String name;
  final List<Contact> contacts;

  const Customer(this.id, this.name, this.contacts);
}

/// One service request, as the dispatcher, the customer and the assigned
/// technician all see it. Immutable: changes go through [copyWith] in
/// `AppState` so every screen updates together.
class ServiceRequest {
  final String id;
  final String title;
  final String description;
  final RequestCategory category;
  final Equipment equipment;
  final String customer;
  final String site;
  final Contact contact;
  final Priority priority;
  final RequestStatus status;

  /// Short technician name ("J. Okafor"), or null while unassigned.
  final String? technician;

  /// "raised 08:12", "raised yesterday", "2 days ago"…
  final String raised;
  final String raisedFull;

  /// When the SLA is breached, or null when the request has no SLA.
  final DateTime? slaDue;

  /// When the technician's visit is booked (PRACFIELD-19), or null.
  final DateTime? scheduledFor;

  /// When the technician started work on site (PRACFIELD-25), or null.
  final DateTime? startedAt;

  /// The technician's diagnosis of the fault (PRACFIELD-26).
  final String? diagnosis;

  /// How the latest visit ended, what was done, and who signed it off
  /// (PRACFIELD-77). Null until a visit is finished.
  final VisitOutcome? outcome;
  final String? workSummary;
  final String? signedOffBy;

  /// Labels of the checklist items the technician has ticked (PRACFIELD-27).
  final Set<String> checksDone;

  /// Parts fitted so far; editable until the job is resolved.
  final List<PartUsed> parts;
  final List<Attachment> attachments;
  final List<Activity> activity;

  const ServiceRequest({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.equipment,
    required this.customer,
    required this.site,
    required this.contact,
    required this.priority,
    required this.status,
    required this.raised,
    required this.raisedFull,
    this.technician,
    this.slaDue,
    this.scheduledFor,
    this.startedAt,
    this.diagnosis,
    this.outcome,
    this.workSummary,
    this.signedOffBy,
    this.checksDone = const {},
    this.parts = const [],
    this.attachments = const [],
    this.activity = const [],
  });

  bool get isUnassigned => technician == null;

  /// Time left before the SLA is breached (negative once overdue), or null
  /// when the SLA no longer applies.
  Duration? slaRemaining(DateTime now) => slaDue == null || !status.isOpen ? null : slaDue!.difference(now);

  SlaState? slaState(DateTime now) {
    final left = slaRemaining(now);
    if (left == null) return null;
    if (left.isNegative) return SlaState.overdue;
    return left <= SlaState.atRiskWindow ? SlaState.atRisk : SlaState.onTrack;
  }

  /// The activity history, starting with a "Request created" entry for
  /// requests whose sample data carries no history of its own.
  List<Activity> get timeline => activity.isNotEmpty
      ? activity
      : [
          Activity(ActivityKind.created, 'Request created', 'Reported by ${contact.name}, ${contact.role}.',
              raisedFull.replaceFirst('Raised ', ''))
        ];

  /// Required checklist items not yet ticked.
  List<ChecklistItem> get missingChecks =>
      category.checklist.where((c) => c.required && !checksDone.contains(c.label)).toList();

  bool get canResolve => missingChecks.isEmpty;

  String get meta => '${equipment.tag} · $raised';

  /// Back in the queue as a new visit (PRACFIELD-76). What was found and
  /// fitted last time stays on record.
  ServiceRequest reopened(List<Activity> activity) => ServiceRequest(
        id: id,
        title: title,
        description: description,
        category: category,
        equipment: equipment,
        customer: customer,
        site: site,
        contact: contact,
        priority: priority,
        status: RequestStatus.newRequest,
        raised: raised,
        raisedFull: raisedFull,
        slaDue: slaDue,
        diagnosis: diagnosis,
        parts: parts,
        attachments: attachments,
        activity: activity,
      );

  ServiceRequest copyWith({
    Priority? priority,
    RequestStatus? status,
    String? technician,
    List<Activity>? activity,
    DateTime? scheduledFor,
    DateTime? startedAt,
    String? diagnosis,
    VisitOutcome? outcome,
    String? workSummary,
    String? signedOffBy,
    Set<String>? checksDone,
    List<PartUsed>? parts,
    List<Attachment>? attachments,
  }) {
    return ServiceRequest(
      id: id,
      title: title,
      description: description,
      category: category,
      equipment: equipment,
      customer: customer,
      site: site,
      contact: contact,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      raised: raised,
      raisedFull: raisedFull,
      technician: technician ?? this.technician,
      slaDue: slaDue,
      scheduledFor: scheduledFor ?? this.scheduledFor,
      startedAt: startedAt ?? this.startedAt,
      diagnosis: diagnosis ?? this.diagnosis,
      outcome: outcome ?? this.outcome,
      workSummary: workSummary ?? this.workSummary,
      signedOffBy: signedOffBy ?? this.signedOffBy,
      checksDone: checksDone ?? this.checksDone,
      parts: parts ?? this.parts,
      attachments: attachments ?? this.attachments,
      activity: activity ?? this.activity,
    );
  }
}

const _priya = Contact('Priya Raman', 'Facilities Manager', '+44 7700 900412', 'p.raman@meridian.co', id: 'priya');
const _tom = Contact('Tom Ellery', 'Kitchen Manager', '+44 7700 900518', 't.ellery@bramblefoods.co', id: 'tom');
const _ade = Contact('Ade Mensah', 'Building Manager', '+44 7700 900233', 'a.mensah@kestrelhouse.co', id: 'ade');
const _lena = Contact('Lena Fischer', 'Site Lead', '+44 7700 900671', 'l.fischer@northgate.co', id: 'lena');
const _owen = Contact('Owen Price', 'Store Manager', '+44 7700 900794', 'o.price@aldwych.co', id: 'owen');

/// SLA deadlines in the sample data are relative to app start, so the demo
/// always shows a mix of on-track, at-risk and overdue requests.
final _now = DateTime.now();

/// [days] from today at [hour]:[minute].
DateTime _at(int days, int hour, int minute) => DateTime(_now.year, _now.month, _now.day + days, hour, minute);

/// Sample data standing in for a backend, newest first.
final sampleRequests = <ServiceRequest>[
  ServiceRequest(
    id: 'SR-4821',
    title: 'Rooftop unit blowing warm air',
    description: 'Unit is running but blowing warm air. Started around 6am and got worse through the '
        'day. Second floor offices are now at 27°C and staff have been moved downstairs. Roof '
        'access is via the north stairwell, key held at reception.',
    category: RequestCategory.hvac,
    equipment: const Equipment(
      tag: 'RTU-04',
      name: 'Rooftop unit RTU-04',
      serial: 'SN 88-2291-C',
      details: {
        'Model': 'Daikin VRV-IV',
        'Installed': 'Mar 2021',
        'Last service': '14 Jun 2026',
        'Warranty': 'Active to 2027',
        'Open requests': '2',
      },
    ),
    customer: 'Meridian Ltd',
    site: 'Meridian House, Floor 2',
    contact: _priya,
    priority: Priority.urgent,
    status: RequestStatus.newRequest,
    raised: 'raised 08:12',
    raisedFull: 'Raised 22 Sep 2026, 08:12 by Priya Raman',
    slaDue: _now.add(const Duration(hours: 2, minutes: 14)),
    attachments: [
      const Attachment('IMG_4471.jpg', 'roof unit, wide'),
      const Attachment('IMG_4472.jpg', 'control panel'),
      const Attachment('IMG_4473.jpg', 'serial plate'),
    ],
    activity: [
      const Activity(ActivityKind.created, 'Request created',
          'Priya Raman submitted the request from the customer app with three photos attached.', '22 Sep 2026 · 08:12'),
      const Activity(ActivityKind.escalated, 'Priority raised to Urgent',
          'Auto-escalated: second floor above 26°C for more than two hours.', '22 Sep 2026 · 08:19'),
      const Activity(ActivityKind.note, 'Customer note added',
          '"Roof access via north stairwell, key at reception. Site open until 18:00."', '22 Sep 2026 · 08:41'),
      const Activity(ActivityKind.waiting, 'Awaiting assignment',
          'Three engineers with rooftop HVAC certification are available this afternoon.', 'Now'),
    ],
  ),
  ServiceRequest(
    id: 'SR-4820',
    title: 'Walk-in freezer icing on coil',
    description: 'Heavy ice build-up on the evaporator coil. Door seal looks fine. Temperature is '
        'holding for now but creeping up between defrost cycles.',
    category: RequestCategory.hvac,
    equipment: const Equipment(tag: 'FRZ-02', name: 'Walk-in freezer FRZ-02', serial: 'SN 41-0087-F'),
    customer: 'Bramble Foods',
    site: 'Bramble Foods, Kitchen 1',
    contact: _tom,
    priority: Priority.high,
    status: RequestStatus.newRequest,
    raised: 'raised 07:48',
    raisedFull: 'Raised 22 Sep 2026, 07:48 by Tom Ellery',
    slaDue: _now.add(const Duration(hours: 3, minutes: 40)),
    attachments: [const Attachment('IMG_2210.jpg', 'iced coil')],
  ),
  ServiceRequest(
    id: 'SR-4818',
    title: 'Boiler pressure dropping overnight',
    description: 'Pressure falls from 1.5 to 0.6 bar overnight. No visible leaks at the boiler. '
        'Topped up twice this week.',
    category: RequestCategory.plumbing,
    equipment: const Equipment(tag: 'BLR-01', name: 'Boiler BLR-01', serial: 'SN 12-5530-B'),
    customer: 'Kestrel House',
    site: 'Kestrel House, Plant room',
    contact: _ade,
    priority: Priority.high,
    status: RequestStatus.assigned,
    technician: 'J. Okafor',
    raised: 'raised 06:30',
    raisedFull: 'Raised 22 Sep 2026, 06:30 by Ade Mensah',
    slaDue: _now.subtract(const Duration(minutes: 25)),
    scheduledFor: _at(0, 14, 0),
  ),
  ServiceRequest(
    id: 'SR-4815',
    title: 'Loading bay door will not latch',
    description: 'Roller door closes but the latch does not engage, so the bay cannot be locked overnight.',
    category: RequestCategory.electrical,
    equipment: const Equipment(tag: 'DR-07', name: 'Loading bay door DR-07'),
    customer: 'Northgate Depot',
    site: 'Northgate Depot, Bay 7',
    contact: _lena,
    priority: Priority.normal,
    status: RequestStatus.onSite,
    technician: 'M. Vella',
    raised: 'raised yesterday',
    raisedFull: 'Raised 21 Sep 2026, 16:05 by Lena Fischer',
    slaDue: _now.add(const Duration(hours: 6, minutes: 30)),
    scheduledFor: _at(0, 9, 30),
    startedAt: _at(0, 9, 42),
    diagnosis: 'Latch solenoid not engaging; coil reads open circuit. Replacement solenoid needed.',
    parts: const [PartUsed('Latch solenoid 24V', 1)],
  ),
  ServiceRequest(
    id: 'SR-4811',
    title: 'Compressor noise on start-up',
    description: 'Loud knocking for about ten seconds every time the compressor starts.',
    category: RequestCategory.hvac,
    equipment: const Equipment(tag: 'CMP-03', name: 'Compressor CMP-03'),
    customer: 'Aldwych Retail',
    site: 'Aldwych Retail, Back of house',
    contact: _owen,
    priority: Priority.normal,
    status: RequestStatus.assigned,
    technician: 'S. Hartley',
    raised: 'raised yesterday',
    raisedFull: 'Raised 21 Sep 2026, 11:20 by Owen Price',
    slaDue: _now.add(const Duration(hours: 19)),
    scheduledFor: _at(1, 10, 0),
  ),
  const ServiceRequest(
    id: 'SR-4807',
    title: 'Thermostat reading 6° low',
    description: 'Wall thermostat in the boardroom reads about 6° below a handheld thermometer.',
    category: RequestCategory.electrical,
    equipment: Equipment(tag: 'THR-11', name: 'Thermostat THR-11'),
    customer: 'Meridian Ltd',
    site: 'Meridian House, Boardroom',
    contact: _priya,
    priority: Priority.low,
    status: RequestStatus.partsHold,
    technician: 'J. Okafor',
    raised: '2 days ago',
    raisedFull: 'Raised 20 Sep 2026, 09:02 by Priya Raman',
  ),
  const ServiceRequest(
    id: 'SR-4796',
    title: 'Fan coil unit leaking into ceiling',
    description: 'Water dripping from the ceiling void above the meeting room. Fan coil unit drip tray overflowing.',
    category: RequestCategory.hvac,
    equipment: Equipment(
      tag: 'FCU-12',
      name: 'Fan coil unit FCU-12',
      serial: 'SN 73-1102-A',
      details: {'Model': 'Carrier 42N', 'Installed': 'Jan 2020', 'Last service': '18 Sep 2026'},
    ),
    customer: 'Meridian Ltd',
    site: 'Meridian House, Floor 3',
    contact: _priya,
    priority: Priority.normal,
    status: RequestStatus.resolved,
    technician: 'J. Okafor',
    raised: '4 days ago',
    raisedFull: 'Raised 17 Sep 2026, 10:15 by Priya Raman',
    diagnosis: 'Condensate pump failed and drain hose split. Replaced both and cleared the drip tray.',
    outcome: VisitOutcome.fixed,
    workSummary: 'Condensate pump failed and drain hose split. Replaced both and cleared the drip tray.',
    signedOffBy: 'Priya Raman',
    parts: [PartUsed('Condensate pump', 1), PartUsed('Drain hose 2 m', 1)],
  ),
  const ServiceRequest(
    id: 'SR-4802',
    title: 'Extractor fan vibration in kitchen',
    description: 'Fan rattles at high speed. Bearing replaced and balanced.',
    category: RequestCategory.hvac,
    equipment: Equipment(tag: 'EXT-05', name: 'Extractor fan EXT-05'),
    customer: 'Bramble Foods',
    site: 'Bramble Foods, Kitchen 2',
    contact: _tom,
    priority: Priority.low,
    status: RequestStatus.resolved,
    technician: 'M. Vella',
    raised: '3 days ago',
    raisedFull: 'Raised 19 Sep 2026, 14:44 by Tom Ellery',
  ),
];
