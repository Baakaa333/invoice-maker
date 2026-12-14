/// Pure, reusable input validation helpers for offline forms.
class AppValidators {
  const AppValidators._();

  static String? requiredText(
    String? value, {
    String message = 'This field is required.',
  }) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }
    return null;
  }

  static String? optionalEmail(
    String? value, {
    String message = 'Enter a valid email address or leave blank.',
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailPattern.hasMatch(trimmed)) {
      return message;
    }
    return null;
  }

  static String? positiveNumber(
    String? value, {
    String message = 'Enter a number greater than 0.',
  }) {
    final parsed = double.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed <= 0) {
      return message;
    }
    return null;
  }

  static String? nonNegativeNumber(
    String? value, {
    String message = 'Enter 0 or a positive number.',
  }) {
    final parsed = double.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed < 0) {
      return message;
    }
    return null;
  }
}
