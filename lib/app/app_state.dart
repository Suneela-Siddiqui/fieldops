import 'package:flutter/widgets.dart';
import '../models/app_notification.dart';
import '../models/billing.dart';
import '../models/service_request.dart';
import '../models/user_role.dart';
import 'device.dart';

/// Who is signed in, as which role, and the shared list of service requests.
///
/// This class keeps everything in memory, which is the demo and what the
/// tests use. `SupabaseAppState` overrides it to work with the real backend.
///
/// Every screen reads it through [AppScope.of], so an assignment made by the
/// dispatcher shows up straight away in the technician's job list.
class AppState extends ChangeNotifier {
  AppState({List<ServiceRequest>? requests}) : _requests = [...(requests ?? sampleRequests)];

  /// The demo customer account and technician account.
  static const demoCustomer = 'Meridian Ltd';
  static const demoTechnician = 'J. Okafor';

  bool _signedIn = false;
  UserRole _role = UserRole.dispatcher;
  final List<ServiceRequest> _requests;
  int _nextId = 4822;

  String _query = '';
  final Map<String, InvoicePayment> _payments = {};
  PaymentDetails? _paymentDetails = const PaymentDetails(
    accountName: 'FieldOps Demo Ltd',
    bankName: 'Example Bank',
    accountNumber: '00-00-00 12345678',
    instructions: 'Demo details. Do not send money.',
  );

  bool get signedIn => _signedIn;

  /// True on sample data, where any password works and roles can be switched.
  bool get isDemo => true;

  /// Shows a message that belongs to no particular screen. Set by the app.
  ValueChanged<String>? onMessage;

  /// The signed-in person and, for customers, their company.
  String get userName => _demoProfiles[_role]?.$1 ?? _role.demoUser.$1;
  String get userPhone => _demoProfiles[_role]?.$2 ?? '';
  final Map<UserRole, (String, String)> _demoProfiles = {};

  /// What they sign in with; empty in the demo.
  String get userEmail => '';
  String get companyName => demoCustomer;

  String get userInitials {
    final parts = userName.split(RegExp(r'[\s.]+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.length == 1 ? parts.first[0] : parts.first[0] + parts.last[0]).toUpperCase();
  }

  /// True after opening a reset link, until a new password is saved.
  bool get recoveringPassword => false;

  /// Text in the request search box; kept here so it survives page changes.
  String get query => _query;

  void setQuery(String q) {
    if (q == _query) return;
    _query = q;
    notifyListeners();
  }

  UserRole get role => _role;

  /// Every engineer the signed-in person may know about.
  List<Technician> get technicians => _technicians;
  List<Technician> _technicians = Technician.roster;

  /// Every company, for dispatch.
  List<Customer> get customers => _customers;
  late List<Customer> _customers = [
    for (final name in {for (final r in _requests) r.customer})
      Customer(name, name, [_requests.firstWhere((r) => r.customer == name).contact]),
  ];

  Technician? technicianNamed(String? shortName) => technicians.where((t) => t.shortName == shortName).firstOrNull;

  /// True until the first load finishes, and why it failed if it did.
  bool get loading => false;
  String? get loadError => null;

  Future<void> reload() async {}

  /// All requests, newest first.
  List<ServiceRequest> get allRequests => List.unmodifiable(_requests);

  /// The requests the current role is allowed to see.
  List<ServiceRequest> get visibleRequests => switch (_role) {
        UserRole.dispatcher => allRequests,
        UserRole.customer => _requests.where((r) => r.customer == demoCustomer).toList(),
        UserRole.technician => _requests.where((r) => r.technician == demoTechnician).toList(),
      };

  ServiceRequest? byId(String id) {
    for (final r in allRequests) {
      if (r.id == id) return r;
    }
    return null;
  }

  void signIn(UserRole role) {
    _role = role;
    _signedIn = true;
    notifyListeners();
  }

  @protected
  void setSession({required bool signedIn, required UserRole role}) {
    _signedIn = signedIn;
    _role = role;
    notifyListeners();
  }

  // The account actions below return what went wrong, or null when it worked.

  /// [login] is an email or an engineer ID. [role] only matters in the demo;
  /// a real account already has one.
  Future<String?> signInWithPassword({required String login, required String password, UserRole? role}) async {
    signIn(role ?? UserRole.customer);
    return null;
  }

  /// Creates a customer account. [signedIn] stays false when the person has
  /// to confirm their email first.
  Future<String?> register({
    required String fullName,
    required String email,
    required String password,
    String company = '',
  }) async {
    signIn(UserRole.customer);
    return null;
  }

  Future<String?> sendPasswordReset(String email) async => null;

  Future<String?> setNewPassword(String password) async => null;

  /// PRACFIELD-79: the signed-in person's own details.
  Future<String?> updateMyProfile({required String name, required String phone}) async {
    _demoProfiles[_role] = (name, phone);
    notifyListeners();
    return null;
  }

  Future<String?> changePassword({required String current, required String password}) async => null;

  void switchRole(UserRole role) {
    if (role == _role) return;
    _role = role;
    notifyListeners();
  }

  Future<void> signOut() async {
    _signedIn = false;
    notifyListeners();
  }

  /// The accounts a dispatcher can raise a request for, as (id, name). Empty
  /// in the demo, where new requests go to the demo customer.
  List<(String, String)> get customerAccounts => const [];

  // The actions below change something on a request. They return false when
  // the change was refused; the reason has then already been shown.

  /// Adds a request from the create-request flow and returns it, or null.
  Future<ServiceRequest?> createRequest({
    required String equipmentName,
    required RequestCategory category,
    required String description,
    Equipment? equipment,
    String site = 'Meridian House',
    Priority priority = Priority.normal,
    List<PickedPhoto> photos = const [],
    String? customerId,
  }) async {
    final id = 'SR-${_nextId++}';
    final tag = 'EQ-${_nextId - 4800}';
    final photoCount = photos.length;
    final request = ServiceRequest(
      id: id,
      title: description.isEmpty ? '$equipmentName needs attention' : _firstSentence(description),
      description: description.isEmpty ? 'No description given.' : description,
      category: category,
      equipment: equipment ?? Equipment(tag: tag, name: equipmentName),
      customer: demoCustomer,
      site: site,
      contact: const Contact('Priya Raman', 'Facilities Manager', '+44 7700 900412', 'p.raman@meridian.co'),
      priority: priority,
      status: RequestStatus.newRequest,
      slaDue: DateTime.now().add(priority.slaWindow),
      raised: 'raised just now',
      raisedFull: 'Raised just now by Priya Raman',
      attachments: [
        for (final (i, p) in photos.indexed) Attachment(p.name, 'photo ${i + 1}'),
      ],
      activity: [
        Activity(
          ActivityKind.created,
          'Request created',
          'Submitted from the customer app${photoCount > 0 ? ' with $photoCount photo${photoCount == 1 ? '' : 's'} attached' : ''}.',
          'Just now',
        ),
      ],
    );
    _requests.insert(0, request);
    notifyListeners();
    return request;
  }

  Future<bool> assign(String id, Technician tech) async {
    _update(id, (r) {
      final history = r.timeline.where((a) => a.kind != ActivityKind.waiting).toList()
        ..add(Activity(ActivityKind.assigned, 'Assigned to ${tech.name}', tech.note, 'Just now'));
      return r.copyWith(
        technician: tech.shortName,
        status: r.status == RequestStatus.newRequest ? RequestStatus.assigned : r.status,
        activity: history,
      );
    });
    return true;
  }

  /// PRACFIELD-21: dispatchers raise or lower a request's priority.
  Future<bool> setPriority(String id, Priority priority) async {
    _update(id, (r) {
      if (r.priority == priority) return r;
      final raised = priority.index < r.priority.index;
      return r.copyWith(
        priority: priority,
        activity: [
          ...r.timeline,
          Activity(
            raised ? ActivityKind.escalated : ActivityKind.note,
            'Priority ${raised ? 'raised' : 'lowered'} to ${priority.label}',
            'Changed by the dispatcher from ${r.priority.label}.',
            'Just now',
          ),
        ],
      );
    });
    return true;
  }

  /// PRACFIELD-19: book the assigned technician's visit. The customer
  /// notification is simulated with a timeline entry until there is a backend.
  Future<bool> schedule(String id, DateTime when) async {
    _update(id, (r) {
      final label = formatDeadline(when, DateTime.now());
      return r.copyWith(
        scheduledFor: when,
        activity: [
          ...r.timeline,
          Activity(ActivityKind.assigned, 'Visit scheduled for $label',
              '${r.technician ?? 'The technician'} will attend. ${r.contact.name} was notified by email.', 'Just now'),
        ],
      );
    });
    return true;
  }

  /// PRACFIELD-25: the technician starts work; the start time is recorded
  /// and the dispatcher sees the job move to In progress.
  Future<bool> startJob(String id, {DateTime? at}) async {
    final when = at ?? DateTime.now();
    _update(id, (r) {
      final resuming = r.startedAt != null;
      return r.copyWith(
        status: RequestStatus.onSite,
        startedAt: r.startedAt ?? when,
        activity: [
          ...r.timeline,
          Activity(ActivityKind.statusChange, resuming ? 'Job resumed' : 'Job started',
              '$demoTechnician ${resuming ? 'resumed' : 'started'} work on site.', formatDeadline(when, when)),
        ],
      );
    });
    return true;
  }

  /// PRACFIELD-26: save or edit the diagnosis while the job is open.
  Future<bool> saveDiagnosis(String id, String text) async {
    final value = text.trim();
    _update(id, (r) {
      if (value.isEmpty || value == r.diagnosis || !r.status.isOpen) return r;
      return r.copyWith(
        diagnosis: value,
        activity: [
          ...r.timeline,
          Activity(
              ActivityKind.note, r.diagnosis == null ? 'Diagnosis recorded' : 'Diagnosis updated', value, 'Just now'),
        ],
      );
    });
    return true;
  }

  /// PRACFIELD-27: tick or untick a checklist item while the job is open.
  Future<bool> setCheck(String id, String label, bool done) async {
    _update(id, (r) {
      if (!r.status.isOpen) return r;
      final next = {...r.checksDone};
      done ? next.add(label) : next.remove(label);
      return r.copyWith(checksDone: next);
    });
    return true;
  }

  /// PRACFIELD-28: add a part, or top up the quantity if it's already listed.
  Future<bool> addPart(String id, String name, int quantity) async {
    final clean = name.trim();
    if (clean.isEmpty || quantity < 1) return false;
    _update(id, (r) {
      if (!r.status.isOpen) return r;
      final i = r.parts.indexWhere((p) => p.name.toLowerCase() == clean.toLowerCase());
      final parts = [...r.parts];
      i == -1 ? parts.add(PartUsed(clean, quantity)) : parts[i] = PartUsed(parts[i].name, parts[i].quantity + quantity);
      return r.copyWith(
        parts: parts,
        activity: [...r.timeline, Activity(ActivityKind.note, 'Part added', '$quantity × $clean', 'Just now')],
      );
    });
    return true;
  }

  /// Change a part's quantity; zero removes it.
  Future<bool> setPartQuantity(String id, String name, int quantity) async {
    _update(id, (r) {
      if (!r.status.isOpen) return r;
      final parts = [
        for (final p in r.parts)
          if (p.name != name) p else if (quantity > 0) PartUsed(p.name, quantity),
      ];
      return r.copyWith(parts: parts);
    });
    return true;
  }

  /// PRACFIELD-46: the technician adds a photo as evidence while on the job.
  Future<bool> addEvidencePhoto(String id, PickedPhoto photo) async {
    final fileName = photo.name;
    _update(id, (r) {
      if (!r.status.isOpen) return r;
      return r.copyWith(
        attachments: [...r.attachments, Attachment(fileName, 'engineer photo')],
        activity: [
          ...r.timeline,
          Activity(ActivityKind.note, 'Photo added', '$demoTechnician added $fileName.', 'Just now')
        ],
      );
    });
    return true;
  }

  /// PRACFIELD-47, 77: the technician finishes the visit. A fix
  /// needs the required checklist done; "needs parts" puts the job on parts
  /// hold for a return visit; "not a fault" closes it without the checklist.
  /// Returns false when a fix is blocked by the checklist.
  Future<bool> closeVisit(
    String id, {
    required VisitOutcome outcome,
    required String summary,
    String? signedBy,
    List<PickedPhoto> afterPhotos = const [],
  }) async {
    final r = byId(id);
    if (r == null || !r.status.isOpen) return false;
    if (outcome == VisitOutcome.fixed && !r.canResolve) return false;
    _update(id, (r) {
      final minutes = r.startedAt == null ? null : DateTime.now().difference(r.startedAt!).inMinutes;
      return r.copyWith(
        status: outcome == VisitOutcome.needsParts ? RequestStatus.partsHold : RequestStatus.resolved,
        diagnosis: r.diagnosis ?? summary,
        outcome: outcome,
        workSummary: summary,
        signedOffBy: signedBy,
        attachments: [...r.attachments, for (final p in afterPhotos) Attachment(p.name, 'after photo')],
        activity: [
          ...r.timeline,
          Activity(
            outcome == VisitOutcome.needsParts ? ActivityKind.escalated : ActivityKind.statusChange,
            outcome.label,
            [
              summary,
              if (signedBy != null && signedBy.isNotEmpty) 'Signed off by $signedBy.',
              if (minutes != null) '$minutes min on site.',
            ].join(' '),
            'Just now',
          ),
        ],
      );
    });
    return true;
  }

  /// PRACFIELD-76: nobody needs to come out any more.
  Future<bool> cancelRequest(String id, String reason) async {
    _update(
        id,
        (r) => r.copyWith(status: RequestStatus.cancelled, activity: [
              ...r.timeline,
              Activity(ActivityKind.statusChange, 'Cancelled by $userName', reason, 'Just now'),
            ]));
    return true;
  }

  /// PRACFIELD-76: the repair didn't hold, so dispatch sends someone again.
  Future<bool> reopenRequest(String id, String reason) async {
    // The first visit's invoice stays; the return visit isn't billed.
    _payments.putIfAbsent(id, () => const InvoicePayment());
    _update(
        id,
        (r) => r.reopened([
              ...r.timeline,
              Activity(ActivityKind.escalated, 'Reopened by $userName', reason, 'Just now'),
            ]));
    return true;
  }

  // Managing people (PRACFIELD-78). Each returns what went wrong, or null.

  /// Adds an engineer, or edits the one with [id].
  Future<String?> saveTechnician({
    String? id,
    required String name,
    required String email,
    String phone = '',
    List<String> skills = const [],
    String note = '',
  }) async {
    final old = _technicians.where((t) => id != null && t.id == id).firstOrNull;
    final parts = name.split(RegExp(r'\s+'));
    final saved = Technician(
      id: old?.id ?? 'demo-${_technicians.length + 1}',
      name: name,
      // The demo's jobs point at the short name, so it stays.
      shortName: old?.shortName ?? (parts.length == 1 ? name : '${name[0]}. ${parts.skip(1).join(' ')}'),
      note: note,
      skills: skills,
      phone: phone,
      engineerId: old?.engineerId ?? 'ENG-${2214 + _technicians.length}',
      email: email,
      hasLogin: old?.hasLogin ?? false,
    );
    _technicians = [
      for (final t in _technicians)
        if (t == old) saved else t,
      if (old == null) saved,
    ];
    notifyListeners();
    return null;
  }

  Future<String?> addCustomer(String name, Contact contact) async {
    if (_customers.any((c) => c.name.toLowerCase() == name.toLowerCase())) {
      return 'You already have a customer called $name.';
    }
    _customers = [..._customers, Customer(name, name, const [])];
    return saveContact(_customers.last, contact);
  }

  Future<String?> renameCustomer(Customer customer, String name) async {
    _replaceCustomer(customer, Customer(customer.id, name, customer.contacts));
    return null;
  }

  Future<String?> saveContact(Customer customer, Contact contact) async {
    final saved = Contact(
        contact.name, contact.role.isEmpty ? Contact.noTitle : contact.role, contact.phone, contact.email,
        id: contact.id.isEmpty ? '${customer.id}-${customer.contacts.length}' : contact.id,
        hasLogin: contact.id.isNotEmpty && contact.hasLogin);
    _replaceCustomer(
        customer,
        Customer(customer.id, customer.name, [
          for (final c in customer.contacts)
            if (c.id == contact.id) saved else c,
          if (contact.id.isEmpty) saved,
        ]));
    return null;
  }

  void _replaceCustomer(Customer old, Customer updated) {
    _customers = [
      for (final c in _customers)
        if (c.id == old.id) updated else c,
    ];
    notifyListeners();
  }

  // Notifications (PRACFIELD-80), newest first. The demo has one per role.

  List<AppNotification> get notifications => _demoNotifications[_role]!;
  int get unreadCount => notifications.where((n) => !n.read).length;

  /// Marks these read, or everything.
  Future<void> markNotificationsRead([List<int>? ids]) async {
    _demoNotifications[_role] = [
      for (final n in notifications) ids == null || ids.contains(n.id) ? n.asRead() : n,
    ];
    notifyListeners();
  }

  final Map<UserRole, List<AppNotification>> _demoNotifications = {
    UserRole.dispatcher: const [
      AppNotification(
          id: 1,
          requestId: 'SR-4821',
          title: 'New request from Meridian Ltd',
          body: 'Rooftop unit blowing warm air',
          when: 'Today 08:12'),
    ],
    UserRole.customer: const [
      AppNotification(
          id: 2,
          requestId: 'SR-4796',
          aboutInvoice: true,
          title: 'Invoice ready',
          body: 'INV-4796 for "Fan coil unit leaking into ceiling".',
          when: 'Yesterday 16:20'),
    ],
    UserRole.technician: const [
      AppNotification(
          id: 3,
          requestId: 'SR-4818',
          title: 'New job for you',
          body: 'Boiler pressure dropping overnight',
          when: 'Today 08:30'),
    ],
  };

  Future<bool> addNote(String id, String note) async {
    final who = switch (_role) {
      UserRole.dispatcher => 'Dispatcher',
      UserRole.customer => 'Customer',
      UserRole.technician => 'Technician',
    };
    _update(id,
        (r) => r.copyWith(activity: [...r.timeline, Activity(ActivityKind.note, '$who note added', note, 'Just now')]));
    return true;
  }

  /// Invoices for the resolved requests this role may see, newest first.
  List<Invoice> get invoices => [
        for (final r in visibleRequests)
          if (r.status == RequestStatus.resolved || _payments.containsKey(r.id))
            Invoice.forRequest(r, payment: _payments[r.id] ?? const InvoicePayment()),
      ];

  /// Where customers send their money, or null until dispatch adds it.
  PaymentDetails? get paymentDetails => _paymentDetails;

  Future<bool> setPaymentDetails(PaymentDetails details) async {
    _paymentDetails = details;
    notifyListeners();
    return true;
  }

  /// The customer says they sent the transfer. Dispatch then checks the bank.
  Future<bool> reportPayment(String requestId, String reference) =>
      _setPayment(requestId, InvoicePayment(reference: reference, reportedAt: DateTime.now()));

  /// Dispatch found the money.
  Future<bool> confirmPayment(String requestId) =>
      _setPayment(requestId, InvoicePayment(reference: _payments[requestId]?.reference ?? '', paidAt: DateTime.now()));

  /// Dispatch can't find the money; the invoice is due again.
  Future<bool> rejectPayment(String requestId, String reason) =>
      _setPayment(requestId, InvoicePayment(reference: _payments[requestId]?.reference ?? '', problem: reason));

  Future<bool> _setPayment(String requestId, InvoicePayment payment) async {
    _payments[requestId] = payment;
    notifyListeners();
    return true;
  }

  void _update(String id, ServiceRequest Function(ServiceRequest) change) {
    final i = _requests.indexWhere((r) => r.id == id);
    if (i == -1) return;
    _requests[i] = change(_requests[i]);
    notifyListeners();
  }

  static String _firstSentence(String text) {
    final line = text.split(RegExp(r'[.\n]')).first.trim();
    return line.length > 60 ? '${line.substring(0, 57)}…' : line;
  }
}

/// Makes [AppState] available to the widget tree and rebuilds dependents
/// when it changes.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Read without subscribing to changes (for event handlers).
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
