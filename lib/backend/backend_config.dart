import 'package:flutter/foundation.dart' show kIsWeb;

/// Where the backend lives. Set both values when building or running:
///
///   flutter run --dart-define-from-file=backend.json
///
/// Without them the app runs as a demo on sample data. The publishable key is
/// safe to ship: access is decided by the rules in `supabase/migrations`.
class BackendConfig {
  BackendConfig._();

  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get isSet => url.isNotEmpty && publishableKey.isNotEmpty;

  /// Engineers sign in with an ID. Their account's email is that ID at this
  /// domain, such as eng-2214@fieldops.example.
  static const engineerEmailDomain = String.fromEnvironment('ENGINEER_EMAIL_DOMAIN', defaultValue: 'fieldops.example');

  /// Where links in sign-up and reset emails open: this site on the web, the
  /// app itself on a phone.
  static String get emailRedirect => kIsWeb
      ? Uri.base.replace(query: '', fragment: '').toString().replaceAll(RegExp(r'[?#]+$'), '')
      : 'com.fieldops.app://auth';
}
