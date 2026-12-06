/// Pure-Dart validators and normalizers (no Flutter imports, easy to unit test).
class Validators {
  Validators._();

  static const String mobileEmpty = 'Please enter your mobile number.';
  static const String mobileInvalid =
      'Please enter a valid Philippine mobile number.';
  static const String passwordEmpty = 'Please enter your password.';
  static const String passwordCreateEmpty = 'Please create a password.';
  static const String passwordTooShort =
      'Password must contain at least 8 characters.';
  static const String confirmEmpty = 'Please confirm your password.';
  static const String passwordMismatch = 'Passwords do not match.';
  static const String agreementRequired =
      'Please accept the Terms and Agreement and Privacy Policy.';

  static const int minPasswordLength = 8;

  static final RegExp _nameRegex =
      RegExp(r"^[A-Za-zÀ-ÖØ-öø-ÿ][A-Za-zÀ-ÖØ-öø-ÿ'’. \-]*$");
  static final RegExp _addressRegex =
      RegExp(r"^[A-Za-z0-9À-ÖØ-öø-ÿ][A-Za-z0-9À-ÖØ-öø-ÿ\s.,#'’()/&\-]*$");
  static final RegExp _nationalNumberRegex = RegExp(r'^9\d{9}$');

  // ---------------------------------------------------------------------------
  // Mobile numbers
  // ---------------------------------------------------------------------------

  /// Returns the 10-digit national number (e.g. `9171234567`) from any common
  /// Philippine format (`0917…`, `+63 917…`, `63917…`, `917-123-4567`), or
  /// null when the input is not a valid Philippine mobile number.
  static String? _nationalNumber(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('63')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return _nationalNumberRegex.hasMatch(digits) ? digits : null;
  }

  /// Normalizes to `+639XXXXXXXXX`, or null if invalid.
  static String? normalizePhilippineMobile(String input) {
    final national = _nationalNumber(input);
    return national == null ? null : '+63$national';
  }

  static String? mobile(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return mobileEmpty;
    if (_nationalNumber(text) == null) return mobileInvalid;
    return null;
  }

  // ---------------------------------------------------------------------------
  // Names and address
  // ---------------------------------------------------------------------------

  static String? firstName(String? value) => _name(
        value,
        empty: 'Please enter your first name.',
        invalid: 'Please enter a valid first name.',
      );

  static String? lastName(String? value) => _name(
        value,
        empty: 'Please enter your last name.',
        invalid: 'Please enter a valid last name.',
      );

  static String? _name(
    String? value, {
    required String empty,
    required String invalid,
  }) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return empty;
    if (!_nameRegex.hasMatch(text)) return invalid;
    return null;
  }

  static String? address(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Please enter your complete address.';
    if (text.length < 5 || !_addressRegex.hasMatch(text)) {
      return 'Please enter a valid address.';
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Passwords
  // ---------------------------------------------------------------------------

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return passwordEmpty;
    return null;
  }

  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return passwordCreateEmpty;
    if (value.length < minPasswordLength) return passwordTooShort;
    return null;
  }

  static String? Function(String?) confirmPassword(
    String Function() currentPassword,
  ) {
    return (String? value) {
      if (value == null || value.isEmpty) return confirmEmpty;
      if (value != currentPassword()) return passwordMismatch;
      return null;
    };
  }
}
