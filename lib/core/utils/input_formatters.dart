import 'package:flutter/services.dart';

/// Formats a Philippine mobile number as `XXX-XXX-XXXX` while typing.
///
/// Letters and symbols are dropped. A leading `0` or `63` (typed or pasted,
/// e.g. `0917…` or `+63 917…`) is removed because the +63 prefix is fixed in
/// the field.
class PhilippineMobileFormatter extends TextInputFormatter {
  const PhilippineMobileFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('63')) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length > 10) {
      digits = digits.substring(0, 10);
    }
    final formatted = _format(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  static String _format(String digits) {
    if (digits.length <= 3) return digits;
    if (digits.length <= 6) {
      return '${digits.substring(0, 3)}-${digits.substring(3)}';
    }
    return '${digits.substring(0, 3)}-${digits.substring(3, 6)}-'
        '${digits.substring(6)}';
  }
}

class AppInputFormatters {
  AppInputFormatters._();

  /// Letters (incl. accented), spaces, periods, hyphens and apostrophes.
  static final List<TextInputFormatter> name = <TextInputFormatter>[
    FilteringTextInputFormatter.allow(RegExp(r"[A-Za-zÀ-ÖØ-öø-ÿ'’. \-]")),
    LengthLimitingTextInputFormatter(40),
  ];

  /// Letters, numbers, spaces and common address punctuation.
  static final List<TextInputFormatter> address = <TextInputFormatter>[
    FilteringTextInputFormatter.allow(
      RegExp(r"[A-Za-z0-9À-ÖØ-öø-ÿ\s.,#'’()/&\-]"),
    ),
    LengthLimitingTextInputFormatter(120),
  ];

  /// Free-form phone entry (09XX XXX XXXX, +63 9XX…); validated separately.
  static final List<TextInputFormatter> mobileFreeForm = <TextInputFormatter>[
    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s\-]')),
    LengthLimitingTextInputFormatter(17),
  ];

  static final List<TextInputFormatter> mobileWithCountryCode =
      <TextInputFormatter>[const PhilippineMobileFormatter()];
}
