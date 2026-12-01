/// Centralized validation rules.
/// Each method returns an error message, or null when the value is valid.
/// Pure Dart (no Flutter imports), so it works with any state management later.
class AppValidators {
  AppValidators._();

  static String? name(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Name is required';
    return null;
  }

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Email is required';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? mobile(String? value) {
    final v = (value ?? '').trim();
    // Egyptian mobile: 01 followed by exactly 9 digits — letters and
    // wrong lengths must not pass ("01abcdefghijk" used to).
    if (!RegExp(r'^01\d{9}$').hasMatch(v)) {
      return 'Enter a valid 11-digit mobile number';
    }
    return null;
  }

  /// ONE password rule everywhere: minimum 6 characters — identical to
  /// Firebase Auth's own minimum, so a password set via the Firebase reset
  /// page is always accepted by the app (and vice versa).
  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }
}
