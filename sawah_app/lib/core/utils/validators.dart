/// Form validation utilities
class Validators {
  Validators._();

  /// Email validation
  static String? email(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email diperlukan';
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailRegex.hasMatch(value)) {
      return 'Email tidak sah';
    }

    return null;
  }

  /// Password validation
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kata laluan diperlukan';
    }

    if (value.length < 6) {
      return 'Kata laluan mestilah sekurang-kurangnya 6 aksara';
    }

    return null;
  }

  /// Required field validation
  static String? required(String? value, [String? fieldName]) {
    if (value == null || value.isEmpty) {
      return '${fieldName ?? 'Field'} diperlukan';
    }
    return null;
  }

  /// Phone number validation
  static String? phoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'Nombor telefon diperlukan';
    }

    final phoneRegex = RegExp(r'^(\+?6?01)[0-46-9]-*[0-9]{7,8}$');

    if (!phoneRegex.hasMatch(value.replaceAll(RegExp(r'\s+'), ''))) {
      return 'Nombor telefon tidak sah';
    }

    return null;
  }

  /// Number validation
  static String? number(String? value, [String? fieldName]) {
    if (value == null || value.isEmpty) {
      return '${fieldName ?? 'Field'} diperlukan';
    }

    if (double.tryParse(value) == null) {
      return '${fieldName ?? 'Field'} mestilah nombor';
    }

    return null;
  }

  /// Positive number validation
  static String? positiveNumber(String? value, [String? fieldName]) {
    final numberError = number(value, fieldName);
    if (numberError != null) return numberError;

    if (double.parse(value!) <= 0) {
      return '${fieldName ?? 'Field'} mestilah nombor positif';
    }

    return null;
  }

  /// Min length validation
  static String? minLength(String? value, int minLength, [String? fieldName]) {
    if (value == null || value.isEmpty) {
      return '${fieldName ?? 'Field'} diperlukan';
    }

    if (value.length < minLength) {
      return '${fieldName ?? 'Field'} mestilah sekurang-kurangnya $minLength aksara';
    }

    return null;
  }

  /// Max length validation
  static String? maxLength(String? value, int maxLength, [String? fieldName]) {
    if (value == null || value.isEmpty) {
      return null; // Optional field
    }

    if (value.length > maxLength) {
      return '${fieldName ?? 'Field'} tidak boleh melebihi $maxLength aksara';
    }

    return null;
  }

  /// URL validation
  static String? url(String? value) {
    if (value == null || value.isEmpty) {
      return 'URL diperlukan';
    }

    final urlRegex = RegExp(
      r'^https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$',
    );

    if (!urlRegex.hasMatch(value)) {
      return 'URL tidak sah';
    }

    return null;
  }
}
