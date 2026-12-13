// Form validators shared by the auth and profile screens.
// Each one returns null when the value is fine, or an error message.
class Validators {
  static final _emailPattern = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  static String? name(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Please enter your name';
    if (s.length < 2) return 'Name is too short';
    return null;
  }

  static String? email(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Please enter your email';
    if (!_emailPattern.hasMatch(s)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? v) {
    final s = v ?? '';
    if (s.isEmpty) return 'Please enter a password';
    if (s.length < 6) return 'Password must be at least 6 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(s) || !RegExp(r'\d').hasMatch(s)) {
      return 'Use at least one letter and one number';
    }
    return null;
  }

  // Optional field: empty is allowed, otherwise 8–15 digits (Bahrain numbers are 8).
  static String? phone(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return null;
    if (!RegExp(r'^\+?[\d\s-]+$').hasMatch(s)) return 'Use digits only';
    final digits = s.replaceAll(RegExp(r'\D'), '').length;
    if (digits < 8 || digits > 15) return 'Enter a valid phone number';
    return null;
  }

  static String? required(String? v, String field) =>
      (v?.trim() ?? '').isEmpty ? 'Please enter $field' : null;

  static String? positiveInt(String? v, String field) {
    final n = int.tryParse(v?.trim() ?? '');
    if (n == null || n <= 0) return 'Enter a valid $field';
    return null;
  }

  static String? price(String? v) {
    final n = double.tryParse(v?.trim() ?? '');
    if (n == null || n <= 0) return 'Required';
    if (n > 50) return 'Too high';
    return null;
  }
}
