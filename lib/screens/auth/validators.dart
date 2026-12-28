/// Form rules for sign in, registration and reset password (PRACFIELD-29).
class Validators {
  Validators._();

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

  static String? required(String? value, String field) =>
      (value == null || value.trim().isEmpty) ? 'Enter your $field.' : null;

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email.';
    return _email.hasMatch(v) ? null : 'Enter a valid email, like name@company.co.';
  }

  static final _engineerId = RegExp(r'^ENG-\d{4}$', caseSensitive: false);

  /// Engineers sign in on the phone with their ID, such as ENG-2214 (PRACFIELD-40).
  static String? engineerId(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email or engineer ID.';
    return _engineerId.hasMatch(v) ? null : 'Engineer IDs look like ENG-2214.';
  }

  /// Engineers who signed up themselves use their email (PRACFIELD-78).
  static String? engineerLogin(String? value) => (value ?? '').contains('@') ? email(value) : engineerId(value);

  /// Sign in only needs something typed; strength rules apply on sign-up.
  static String? password(String? value) => (value == null || value.isEmpty) ? 'Enter your password.' : null;

  static String? newPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Choose a password.';
    if (passwordStrength(v) < 4) return 'Use 12 or more characters with upper and lower case and a number.';
    return null;
  }

  /// 0 to 4: one point each for length (12+), lower case, upper case, and a
  /// number or symbol.
  static int passwordStrength(String v) {
    var score = 0;
    if (v.length >= 12) score++;
    if (RegExp(r'[a-z]').hasMatch(v)) score++;
    if (RegExp(r'[A-Z]').hasMatch(v)) score++;
    if (RegExp(r'[0-9\W_]').hasMatch(v)) score++;
    return score;
  }
}
