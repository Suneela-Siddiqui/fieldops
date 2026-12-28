import 'dart:async';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../app/app_state.dart';
import '../app/device.dart';
import '../models/app_notification.dart';
import '../models/billing.dart';
import '../models/service_request.dart';
import '../models/user_role.dart';
import 'backend_config.dart';
import 'mappers.dart';

/// [AppState] backed by Supabase. The server decides who may see and change
/// what (see `supabase/migrations`); this class signs people in and keeps the
/// screens in step with it.
class SupabaseAppState extends AppState {
  SupabaseAppState(this._client) : super(requests: const []) {
    _authEvents = _client.auth.onAuthStateChange.listen(_onAuthEvent, onError: (Object e) {
      // A used or expired email link ends up here.
      onMessage?.call(friendlyError(e));
    });
  }

  /// Connects to the backend and restores the last session.
  static Future<SupabaseAppState> connect() async {
    await Supabase.initialize(url: BackendConfig.url, publishableKey: BackendConfig.publishableKey);
    final state = SupabaseAppState(Supabase.instance.client);
    final user = state._client.auth.currentUser;
    if (user != null) await state._open(user.id);
    return state;
  }

  final SupabaseClient _client;
  late final StreamSubscription<AuthState> _authEvents;

  String? _userId;
  Future<void>? _opening;
  bool _recovering = false;
  String _name = '';
  String _phone = '';
  String _company = '';

  bool _loaded = false;
  String? _loadError;
  List<ServiceRequest> _requests = const [];
  List<Invoice> _invoices = const [];
  PaymentDetails? _paymentDetails;
  List<Technician> _technicians = const [];
  List<Customer> _customers = const [];
  List<AppNotification> _notifications = const [];

  /// Checklist items by id. Categories share some labels. They only change with a release.
  Map<int, (RequestCategory, String)> _checklist = const {};

  /// Links to photos by storage path, with the time each one was made.
  final Map<String, (String, DateTime)> _photoUrls = {};

  /// Photos already uploaded, so trying again after an error skips them.
  final Set<PickedPhoto> _sent = Set.identity();

  RealtimeChannel? _live;
  Timer? _refresh;

  static const _bucket = 'request-photos';

  @override
  bool get isDemo => false;

  @override
  bool get loading => signedIn && !_loaded;

  @override
  String? get loadError => _loadError;

  /// The server only sends what the role may see, so both lists are the same.
  @override
  List<ServiceRequest> get allRequests => _requests;

  @override
  List<ServiceRequest> get visibleRequests => _requests;

  @override
  List<Technician> get technicians => _technicians;

  @override
  List<Invoice> get invoices => _invoices;

  @override
  PaymentDetails? get paymentDetails => _paymentDetails;

  @override
  List<(String, String)> get customerAccounts => [for (final c in _customers) (c.id, c.name)];

  @override
  List<Customer> get customers => _customers;

  @override
  List<AppNotification> get notifications => _notifications;

  @override
  bool get recoveringPassword => _recovering;

  @override
  String get userName => _name;

  @override
  String get userPhone => _phone;

  @override
  String get userEmail => _client.auth.currentUser?.email ?? '';

  @override
  String get companyName => _company;

  // Session ------------------------------------------------------------------

  void _onAuthEvent(AuthState event) {
    if (event.event == AuthChangeEvent.passwordRecovery) _recovering = true;
    final user = event.session?.user;
    if (user == null) {
      _close();
    } else {
      _open(user.id);
    }
  }

  /// Loads the signed-in person's account, once per sign in.
  Future<void> _open(String userId) {
    if (_userId == userId) return _opening ?? Future.value();
    _userId = userId;
    return _opening = _loadAccount(userId);
  }

  Future<void> _loadAccount(String userId) async {
    try {
      await _loadProfile(userId);
      await _loadRequests(userId);
      _loadError = null;
      if (_userId == userId) _listen();
    } catch (e) {
      if (_userId != userId) return;
      _loadError = friendlyError(e);
      // Keep the session: Retry picks up from here.
      setSession(signedIn: true, role: role);
    }
  }

  @override
  Future<void> reload() async {
    final userId = _userId;
    if (userId == null) return;
    await (_opening = _loadAccount(userId));
    notifyListeners();
  }

  Future<void> _loadRequests(String userId) async {
    final [rows, technicians, customers, paymentDetails, notifications, checklist] = await Future.wait<List<Row>>([
      _client.from('service_requests').select(requestColumns).order('created_at', ascending: false),
      _client.from('technicians').select('*, technician_logins(email)').order('name'),
      _client.from('customers').select('id, name, contacts(*)').order('name'),
      _client.from('payment_details').select(),
      _client.from('notifications').select().order('id', ascending: false).limit(50),
      _checklist.isEmpty ? _client.from('checklist_items').select('id, category, label') : Future.value(const <Row>[]),
    ]);
    if (_userId != userId) return; // signed out meanwhile
    if (checklist.isNotEmpty) {
      _checklist = {
        for (final c in checklist)
          c['id'] as int: (RequestCategory.values.byName(c['category'] as String), c['label'] as String),
      };
    }
    _customers = [for (final c in customers) customerFromRow(c)];
    _paymentDetails = paymentDetails.isEmpty ? null : paymentDetailsFromRow(paymentDetails.single);
    _technicians = [for (final t in technicians) technicianFromRow(t)];

    await _signPhotos(rows);
    if (_userId != userId) return;

    final now = DateTime.now();
    _notifications = [for (final n in notifications) notificationFromRow(n, now)];
    final requests = <ServiceRequest>[];
    final invoices = <Invoice>[];
    final photoUrls = _photoUrls.map((path, link) => MapEntry(path, link.$1));
    for (final row in rows) {
      final request = requestFromRow(row, checklist: _checklist, now: now, photoUrls: photoUrls);
      requests.add(request);
      final invoice = invoiceFromRow(row, request);
      if (invoice != null) invoices.add(invoice);
    }
    _requests = List.unmodifiable(requests);
    _invoices = List.unmodifiable(invoices);
    _loaded = true;
    notifyListeners();
  }

  /// Photos are private, so each one needs a link that expires. Links are
  /// reused until they are about to, which keeps loaded images on screen.
  Future<void> _signPhotos(List<Row> rows) async {
    const lifetime = Duration(hours: 1);
    final now = DateTime.now();
    _photoUrls.removeWhere((_, link) => now.difference(link.$2) > lifetime - const Duration(minutes: 10));
    final paths = [
      for (final row in rows)
        for (final a in (row['attachments'] as List).cast<Row>())
          if (a['storage_path'] case final String path when !_photoUrls.containsKey(path)) path,
    ];
    if (paths.isEmpty) return;
    try {
      final links = await _client.storage.from(_bucket).createSignedUrlsResult(paths, lifetime.inSeconds);
      for (final link in links.whereType<SignedUrlSuccess>()) {
        _photoUrls[link.path] = (link.signedUrl, now);
      }
    } catch (_) {
      // The request is still useful without its pictures.
    }
  }

  // Live updates --------------------------------------------------------------

  /// Reloads shortly after anyone changes a request this person can see.
  void _listen() {
    if (_live != null) return;
    var connected = false;
    final channel = _client.channel('requests');
    for (final table in [
      'service_requests',
      'activity',
      'attachments',
      'request_checks',
      'request_parts',
      'invoices',
      'notifications',
    ]) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => _refreshSoon(),
      );
    }
    _live = channel
      ..subscribe((status, _) {
        if (status != RealtimeSubscribeStatus.subscribed) return;
        // Back online: catch up on what was missed.
        if (connected) _refreshSoon();
        connected = true;
      });
  }

  void _refreshSoon() {
    _refresh?.cancel();
    // One action writes several rows; load once for all of them.
    _refresh = Timer(const Duration(milliseconds: 400), () async {
      final userId = _userId;
      if (userId == null) return;
      try {
        await _loadRequests(userId);
      } catch (_) {
        // The next change or reconnect tries again.
      }
    });
  }

  void _stopListening() {
    _refresh?.cancel();
    final channel = _live;
    _live = null;
    if (channel != null) _client.removeChannel(channel);
  }

  Future<void> _loadProfile(String userId) async {
    final me = await _client
        .from('profiles')
        .select('role, full_name, phone, company_name, customers(name), contacts(phone), technicians(phone)')
        .eq('id', userId)
        .single();
    if (_userId != userId) return; // signed out meanwhile
    _name = me['full_name'] as String;
    // Dispatch may have corrected the number others see.
    final shown = (me['technicians'] ?? me['contacts']) as Row?;
    _phone = (shown ?? me)['phone'] as String;
    _company = (me['customers'] as Map?)?['name'] as String? ?? me['company_name'] as String;
    setSession(signedIn: true, role: UserRole.values.byName(me['role'] as String));
  }

  void _close() {
    if (_userId == null) return;
    _userId = null;
    _opening = null;
    _recovering = false;
    _name = '';
    _phone = '';
    _company = '';
    _loaded = false;
    _loadError = null;
    _photoUrls.clear();
    _sent.clear();
    _stopListening();
    _requests = const [];
    _invoices = const [];
    _paymentDetails = null;
    _technicians = const [];
    _customers = const [];
    _notifications = const [];
    setSession(signedIn: false, role: UserRole.customer);
  }

  @override
  Future<String?> signInWithPassword({required String login, required String password, UserRole? role}) =>
      _attempt(() async {
        final id = login.trim().toLowerCase();
        final email = id.contains('@') ? id : '$id@${BackendConfig.engineerEmailDomain}';
        final result = await _client.auth.signInWithPassword(email: email, password: password);
        await _open(result.user!.id);
      });

  @override
  Future<String?> register({
    required String fullName,
    required String email,
    required String password,
    String company = '',
  }) =>
      _attempt(() async {
        final result = await _client.auth.signUp(
          email: email.trim(),
          password: password,
          data: {'full_name': fullName, if (company.isNotEmpty) 'company': company},
          emailRedirectTo: BackendConfig.emailRedirect,
        );
        // No session yet when the project asks people to confirm their email.
        if (result.session != null) await _open(result.user!.id);
      });

  @override
  Future<String?> sendPasswordReset(String email) => _attempt(
        () => _client.auth.resetPasswordForEmail(email.trim(), redirectTo: BackendConfig.emailRedirect),
      );

  @override
  Future<String?> setNewPassword(String password) => _attempt(() async {
        await _client.auth.updateUser(UserAttributes(password: password));
        _recovering = false;
        notifyListeners();
      });

  @override
  Future<String?> updateMyProfile({required String name, required String phone}) async {
    final error = await _save('update_my_profile', {'p_name': name, 'p_phone': phone});
    if (error == null) {
      _name = name;
      _phone = phone;
      notifyListeners();
    }
    return error;
  }

  /// Asks for the current password, so nobody can lock someone out of a
  /// computer they left signed in.
  @override
  Future<String?> changePassword({required String current, required String password}) => _attempt(() async {
        try {
          await _client.auth.signInWithPassword(email: userEmail, password: current);
        } on AuthException catch (e) {
          if (e.code == 'invalid_credentials') throw const AuthException('Your current password is not right.');
          rethrow;
        }
        await _client.auth.updateUser(UserAttributes(password: password));
      });

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Offline: the session on this device is still cleared.
    }
    _close();
  }

  // Actions ------------------------------------------------------------------
  // Each one calls a function in supabase/migrations, which checks the rules
  // and writes the timeline entry, then loads the result.

  @override
  Future<ServiceRequest?> createRequest({
    required String equipmentName,
    required RequestCategory category,
    required String description,
    Equipment? equipment,
    String site = '',
    Priority priority = Priority.normal,
    List<PickedPhoto> photos = const [],
    String? customerId,
  }) async {
    String? id;
    final done = await _act(() async {
      final row = await _client.rpc('create_request', params: {
        'p_category': category.name,
        'p_description': description,
        'p_site': site,
        'p_priority': priority.name,
        'p_equipment_id': equipment?.id ?? _knownEquipment(equipmentName, customerId),
        'p_equipment_name': equipmentName,
        'p_customer_id': customerId,
      }) as Row;
      id = row['id'] as String;
    });
    if (!done) return null;
    if (photos.isNotEmpty) {
      final error = await _attempt(() => _uploadPhotos(id!, photos, 'customer photo'));
      if (error != null) onMessage?.call('$id was created, but not every photo was sent. $error');
      await _tryRefresh();
    }
    final created = byId(id!);
    if (created == null) onMessage?.call('$id was created. It will show once you are back online.');
    return created;
  }

  /// Typing the name or tag of registered equipment reuses its record.
  String? _knownEquipment(String typed, String? customerId) {
    final text = typed.trim().toLowerCase();
    final customer = _customers.where((c) => c.id == customerId).firstOrNull?.name;
    return _requests
        .where((r) => customer == null || r.customer == customer)
        .map((r) => r.equipment)
        .where((e) => e.name.toLowerCase() == text || e.tag.toLowerCase() == text)
        .firstOrNull
        ?.id;
  }

  @override
  Future<bool> assign(String id, Technician tech) =>
      _call('assign_technician', {'p_request_id': id, 'p_technician_id': tech.id});

  @override
  Future<bool> setPriority(String id, Priority priority) =>
      _call('set_priority', {'p_request_id': id, 'p_priority': priority.name});

  @override
  Future<bool> schedule(String id, DateTime when) =>
      _call('schedule_visit', {'p_request_id': id, 'p_when': when.toUtc().toIso8601String()});

  /// The server records its own start time, so [at] is not used.
  @override
  Future<bool> startJob(String id, {DateTime? at}) => _call('start_job', {'p_request_id': id});

  @override
  Future<bool> saveDiagnosis(String id, String text) => _call('save_diagnosis', {'p_request_id': id, 'p_text': text});

  @override
  Future<bool> setCheck(String id, String label, bool done) {
    final category = byId(id)?.category;
    final item = _checklist.entries.where((e) => e.value == (category, label)).firstOrNull;
    return _call('set_check', {'p_request_id': id, 'p_item_id': item?.key, 'p_done': done});
  }

  @override
  Future<bool> addPart(String id, String name, int quantity) async {
    if (name.trim().isEmpty || quantity < 1) return false;
    return _call('add_part', {'p_request_id': id, 'p_name': name.trim(), 'p_quantity': quantity});
  }

  @override
  Future<bool> setPartQuantity(String id, String name, int quantity) async {
    final part = byId(id)?.parts.where((p) => p.name == name).firstOrNull;
    if (part == null) return false;
    return _call('set_part_quantity', {'p_request_id': id, 'p_part_id': part.id, 'p_quantity': quantity});
  }

  @override
  Future<bool> addNote(String id, String note) => _call('add_note', {'p_request_id': id, 'p_note': note});

  @override
  Future<bool> closeVisit(
    String id, {
    required VisitOutcome outcome,
    required String summary,
    String? signedBy,
    List<PickedPhoto> afterPhotos = const [],
  }) =>
      _act(() async {
        // First, because a closed request takes no more photos.
        await _uploadPhotos(id, afterPhotos, 'after photo');
        await _client.rpc('close_visit', params: {
          'p_request_id': id,
          'p_outcome': outcomeCodes[outcome],
          'p_summary': summary,
          'p_signed_by': signedBy,
        });
      });

  @override
  Future<bool> addEvidencePhoto(String id, PickedPhoto photo) =>
      _act(() => _uploadPhotos(id, [photo], 'engineer photo'));

  Future<void> _uploadPhotos(String id, List<PickedPhoto> photos, String caption) async {
    for (final photo in photos) {
      final bytes = photo.bytes;
      if (bytes == null || _sent.contains(photo)) continue;
      final extension = photo.name.contains('.') ? photo.name.split('.').last.toLowerCase() : 'jpg';
      final path = '$id/${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}.$extension';
      await _client.storage.from(_bucket).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: _imageTypes[extension] ?? 'application/octet-stream'),
          );
      await _client.rpc('add_attachment', params: {
        'p_request_id': id,
        'p_storage_path': path,
        'p_file_name': photo.name,
        'p_caption': caption,
      });
      _sent.add(photo);
    }
  }

  static final _random = Random();

  /// The types the storage bucket accepts.
  static const _imageTypes = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'heic': 'image/heic',
  };

  @override
  Future<bool> cancelRequest(String id, String reason) =>
      _call('cancel_request', {'p_request_id': id, 'p_reason': reason});

  @override
  Future<bool> reopenRequest(String id, String reason) =>
      _call('reopen_request', {'p_request_id': id, 'p_reason': reason});

  @override
  Future<bool> setPaymentDetails(PaymentDetails details) => _call('set_payment_details', {
        'p_account_name': details.accountName,
        'p_bank_name': details.bankName,
        'p_account_number': details.accountNumber,
        'p_instructions': details.instructions,
      });

  @override
  Future<bool> reportPayment(String requestId, String reference) =>
      _callOnInvoice('report_payment', requestId, {'p_reference': reference});

  @override
  Future<bool> confirmPayment(String requestId) => _callOnInvoice('confirm_payment', requestId);

  @override
  Future<bool> rejectPayment(String requestId, String reason) =>
      _callOnInvoice('reject_payment', requestId, {'p_reason': reason});

  @override
  Future<void> markNotificationsRead([List<int>? ids]) async {
    // Shown straight away; a failure puts them back on the next load.
    _notifications = [for (final n in _notifications) ids == null || ids.contains(n.id) ? n.asRead() : n];
    notifyListeners();
    await _call('mark_notifications_read', {'p_ids': ids});
  }

  // People -------------------------------------------------------------------

  @override
  Future<String?> saveTechnician({
    String? id,
    required String name,
    required String email,
    String phone = '',
    List<String> skills = const [],
    String note = '',
  }) =>
      _save('save_technician', {
        'p_id': id,
        'p_name': name,
        'p_email': email,
        'p_phone': phone,
        'p_skills': skills,
        'p_note': note,
      });

  @override
  Future<String?> addCustomer(String name, Contact contact) => _save('add_customer', {
        'p_name': name,
        'p_contact_name': contact.name,
        'p_job_title': contact.role,
        'p_phone': contact.phone,
        'p_email': contact.email,
      });

  @override
  Future<String?> renameCustomer(Customer customer, String name) =>
      _save('rename_customer', {'p_id': customer.id, 'p_name': name});

  @override
  Future<String?> saveContact(Customer customer, Contact contact) => _save('save_contact', {
        'p_customer_id': customer.id,
        'p_id': contact.id.isEmpty ? null : contact.id,
        'p_name': contact.name,
        'p_job_title': contact.role,
        'p_phone': contact.phone,
        'p_email': contact.email,
      });

  /// Like [_call], but returns what went wrong so a form can show it.
  Future<String?> _save(String function, Map<String, dynamic> params) async {
    final error = await _attempt(() => _client.rpc(function, params: params));
    if (error == null) await _tryRefresh();
    return error;
  }

  Future<bool> _callOnInvoice(String function, String requestId, [Map<String, dynamic> params = const {}]) async {
    final invoice = _invoices.where((i) => i.request.id == requestId).firstOrNull;
    if (invoice == null) return false;
    return _call(function, {'p_invoice_id': invoice.id, ...params});
  }

  Future<bool> _call(String function, Map<String, dynamic> params) => _act(() => _client.rpc(function, params: params));

  /// Runs a change and refreshes the lists. When the server refuses, the
  /// person is told why and this returns false.
  Future<bool> _act(Future<void> Function() change) async {
    final error = await _attempt(change);
    if (error != null) {
      onMessage?.call(error);
      return false;
    }
    await _tryRefresh();
    return true;
  }

  Future<void> _tryRefresh() async {
    try {
      if (_userId case final userId?) await _loadRequests(userId);
    } catch (_) {
      // Saved, but the refresh failed: the change shows on the next load.
    }
  }

  // Helpers ------------------------------------------------------------------

  /// Runs [action] and returns what went wrong, or null.
  Future<String?> _attempt(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  @override
  void dispose() {
    _stopListening();
    _authEvents.cancel();
    super.dispose();
  }
}

/// What to tell the person when the backend says no.
String friendlyError(Object e) => switch (e) {
      AuthRetryableFetchException() => _offline,
      AuthException(code: 'invalid_credentials') => "That sign-in and password don't match.",
      AuthException(code: 'email_not_confirmed') => 'Confirm your email first. The link is in your inbox.',
      AuthException(code: 'user_already_exists') => 'There is already an account with that email. Sign in instead.',
      AuthException(code: 'same_password') => 'Choose a password you have not used before.',
      AuthException(code: 'over_email_send_rate_limit' || 'over_request_rate_limit') =>
        'Too many tries. Wait a minute, then try again.',
      AuthException(code: 'otp_expired' || 'flow_state_expired' || 'flow_state_not_found') =>
        'That link has expired. Ask for a new one.',
      AuthException(:final message) => message,
      // Raised by the functions in supabase/migrations, written for people.
      PostgrestException(code: 'P0001' || 'P0002' || '42501', :final message) => message,
      StorageException(statusCode: '415' || '400', :final message) when message.contains('mime') =>
        'Photos can be JPG, PNG, WebP or HEIC.',
      PostgrestException() || StorageException() => 'Something went wrong. Please try again.',
      _ => _offline,
    };

const _offline = "Can't reach FieldOps. Check your connection and try again.";
