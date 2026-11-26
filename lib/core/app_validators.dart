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
    final v = value ?? '';
    if (v.length < 11) return 'Mobile number must be 11 digits';
    if (!v.startsWith('01')) return 'Invalid number';
    return null;
  }

  /// Returns ONLY the failed rules, one per line.
  static String? password(String? value) {
    final v = value ?? '';
    final errors = <String>[];

    if (v.length <= 6) {
      errors.add('Password must be longer than 6 characters');
    }
    if (!RegExp(r'[A-Z]').hasMatch(v)) {
      errors.add('Password must contain at least one capital letter');
    }
    if (!RegExp(r'[0-9]').hasMatch(v)) {
      errors.add('Password must contain at least one digit');
    }
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(v)) {
      errors.add(
        'Password must contain at least one special character (@ # \$ ! % & *)',
      );
    }

    return errors.isEmpty ? null : errors.join('\n');
  }
}
