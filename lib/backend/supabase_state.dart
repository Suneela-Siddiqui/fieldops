import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../app/app_state.dart';
import '../models/user_role.dart';
import 'backend_config.dart';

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
  String _company = '';

  @override
  bool get isDemo => false;

  @override
  bool get recoveringPassword => _recovering;

  @override
  String get userName => _name;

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
    final me = await _client
        .from('profiles')
        .select('role, full_name, company_name, customers(name), technicians(short_name)')
        .eq('id', userId)
        .single();
    if (_userId != userId) return; // signed out meanwhile
    _name = me['full_name'] as String;
    _company = (me['customers'] as Map?)?['name'] as String? ?? me['company_name'] as String;
    setSession(signedIn: true, role: UserRole.values.byName(me['role'] as String));
  }

  void _close() {
    if (_userId == null) return;
    _userId = null;
    _opening = null;
    _recovering = false;
    _name = '';
    _company = '';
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
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Offline: the session on this device is still cleared.
    }
    _close();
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
      PostgrestException() || StorageException() => 'Something went wrong. Please try again.',
      _ => _offline,
    };

const _offline = "Can't reach FieldOps. Check your connection and try again.";
