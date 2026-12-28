import 'package:flutter/widgets.dart';
import '../models/billing.dart';
import '../models/service_request.dart';
import '../models/user_role.dart';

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
  final Set<String> _paidInvoices = {};

  bool get signedIn => _signedIn;

  /// True on sample data, where any password works and roles can be switched.
  bool get isDemo => true;

  /// Shows a message that belongs to no particular screen. Set by the app.
  ValueChanged<String>? onMessage;

  /// The signed-in person and, for customers, their company.
  String get userName => _role.demoUser.$1;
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
  List<Technician> get technicians => Technician.roster;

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

  void switchRole(UserRole role) {
    if (role == _role) return;
    _role = role;
    notifyListeners();
  }

  Future<void> signOut() async {
    _signedIn = false;
    notifyListeners();
  }

  /// Adds a request from the create-request flow and returns it.
  ServiceRequest createRequest({
    required String equipmentName,
    required RequestCategory category,
    required String description,
    required int photoCount,
    Equipment? equipment,
    String site = 'Meridian House',
    Priority priority = Priority.normal,
    List<String> photoNames = const [],
  }) {
    final id = 'SR-${_nextId++}';
    final tag = 'EQ-${_nextId - 4800}';
    final photos = photoNames.isNotEmpty ? photoNames : [for (var i = 0; i < photoCount; i++) 'IMG_${5100 + i}.jpg'];
    photoCount = photos.length;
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
        for (final (i, name) in photos.indexed) Attachment(name, 'photo ${i + 1}'),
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

  void assign(String id, Technician tech) {
    _update(id, (r) {
      final history = r.timeline.where((a) => a.kind != ActivityKind.waiting).toList()
        ..add(Activity(ActivityKind.assigned, 'Assigned to ${tech.name}', tech.note, 'Just now'));
      return r.copyWith(
        technician: tech.shortName,
        status: r.status == RequestStatus.newRequest ? RequestStatus.assigned : r.status,
        activity: history,
      );
    });
  }

  /// PRACFIELD-21: dispatchers raise or lower a request's priority.
  void setPriority(String id, Priority priority) {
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
  }

  /// PRACFIELD-19: book the assigned technician's visit. The customer
  /// notification is simulated with a timeline entry until there is a backend.
  void schedule(String id, DateTime when) {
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
  }

  /// PRACFIELD-25: the technician starts work; the start time is recorded
  /// and the dispatcher sees the job move to In progress.
  void startJob(String id, {DateTime? at}) {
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
  }

  /// PRACFIELD-26: save or edit the diagnosis while the job is open.
  void saveDiagnosis(String id, String text) {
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
  }

  /// PRACFIELD-27: tick or untick a checklist item while the job is open.
  void setCheck(String id, String label, bool done) {
    _update(id, (r) {
      if (!r.status.isOpen) return r;
      final next = {...r.checksDone};
      done ? next.add(label) : next.remove(label);
      return r.copyWith(checksDone: next);
    });
  }

  /// PRACFIELD-28: add a part, or top up the quantity if it's already listed.
  void addPart(String id, String name, int quantity) {
    final clean = name.trim();
    if (clean.isEmpty || quantity < 1) return;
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
  }

  /// Change a part's quantity; zero removes it.
  void setPartQuantity(String id, String name, int quantity) {
    _update(id, (r) {
      if (!r.status.isOpen) return r;
      final parts = [
        for (final p in r.parts)
          if (p.name != name) p else if (quantity > 0) PartUsed(p.name, quantity),
      ];
      return r.copyWith(parts: parts);
    });
  }

  /// PRACFIELD-46: the technician adds a photo as evidence while on the job.
  void addEvidencePhoto(String id, String fileName) {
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
  }

  /// PRACFIELD-47: the technician closes the visit from the phone. A fix
  /// needs the required checklist done; "needs parts" puts the job on parts
  /// hold for a return visit; "not a fault" closes it without the checklist.
  /// Returns false when a fix is blocked by the checklist.
  bool closeVisit(
    String id, {
    required VisitOutcome outcome,
    required String summary,
    String? signedBy,
    List<String> afterPhotos = const [],
  }) {
    final r = byId(id);
    if (r == null || !r.status.isOpen) return false;
    if (outcome == VisitOutcome.fixed && !r.canResolve) return false;
    _update(id, (r) {
      final minutes = r.startedAt == null ? null : DateTime.now().difference(r.startedAt!).inMinutes;
      return r.copyWith(
        status: outcome == VisitOutcome.needsParts ? RequestStatus.partsHold : RequestStatus.resolved,
        diagnosis: r.diagnosis ?? summary,
        attachments: [...r.attachments, for (final p in afterPhotos) Attachment(p, 'after photo')],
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

  void setStatus(String id, RequestStatus status) {
    _update(id, (r) {
      // A job can't be resolved until its required checklist items are done.
      if (status == RequestStatus.resolved && !r.canResolve) return r;
      final history = [
        ...r.timeline,
        Activity(ActivityKind.statusChange, 'Marked ${status.label.toLowerCase()}', 'Updated by $demoTechnician.',
            'Just now'),
      ];
      return r.copyWith(status: status, activity: history);
    });
  }

  void addNote(String id, String note) {
    final who = switch (_role) {
      UserRole.dispatcher => 'Dispatcher',
      UserRole.customer => 'Customer',
      UserRole.technician => 'Technician',
    };
    _update(id,
        (r) => r.copyWith(activity: [...r.timeline, Activity(ActivityKind.note, '$who note added', note, 'Just now')]));
  }

  /// Invoices for the customer's resolved requests, newest first.
  List<Invoice> get invoices => [
        for (final r in visibleRequests)
          if (r.status == RequestStatus.resolved) Invoice.forRequest(r, paid: _paidInvoices.contains(r.id)),
      ];

  void payInvoice(String requestId) {
    if (_paidInvoices.add(requestId)) notifyListeners();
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
