/// Centralized, reusable form validation logic.
///
/// Keeping validation rules here (instead of inline inside widgets) means
/// the same rules can be reused across screens and unit-tested in
/// isolation from any UI code.
class Validators {
  Validators._();

  static final RegExp _emailRegex =
      RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,4}$');

  static final RegExp _upperCaseRegex = RegExp(r'[A-Z]');

  static final RegExp _specialCharRegex =
      RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-+=~`\[\];/\\]');

  /// Fails if [value] is null or contains only whitespace.
  static String? validateNotEmpty(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  /// Validates that [value] is a non-empty, well-formed email address.
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Enforces the password policy:
  /// - at least 6 characters
  /// - at least 1 uppercase letter
  /// - at least 1 special character
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    if (!_upperCaseRegex.hasMatch(value)) {
      return 'Password must contain at least 1 uppercase letter';
    }
    if (!_specialCharRegex.hasMatch(value)) {
      return 'Password must contain at least 1 special character';
    }
    return null;
  }

  /// Validates that [value] matches the original [password].
  static String? validateConfirmPassword(String? value, String? password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != password) {
      return 'Passwords do not match';
    }
    return null;
  }

  /// Validates that a gender option has been selected.
  static String? validateGender(Object? value) {
    if (value == null) {
      return 'Please select a gender';
    }
    return null;
  }
}
