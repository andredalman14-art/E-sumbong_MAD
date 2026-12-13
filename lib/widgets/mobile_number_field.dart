import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../core/utils/input_formatters.dart';
import '../core/utils/validators.dart';
import 'custom_text_field.dart';

/// Philippine mobile number input.
///
/// With [showCountryCode] (login, registration) the +63 prefix is fixed and
/// the number auto-formats as XXX-XXX-XXXX. Without it (forgot password) the
/// user may type 09XX XXX XXXX or +63 9XX XXX XXXX.
class MobileNumberField extends StatelessWidget {
  const MobileNumberField({
    super.key,
    required this.controller,
    this.label = 'Mobile Number',
    this.focusNode,
    this.validator = Validators.mobile,
    this.autovalidateMode,
    this.textInputAction = TextInputAction.next,
    this.onFieldSubmitted,
    this.showCountryCode = true,
  });

  final TextEditingController controller;
  final String label;
  final FocusNode? focusNode;
  final String? Function(String?)? validator;
  final AutovalidateMode? autovalidateMode;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final bool showCountryCode;

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      label: label,
      hint: showCountryCode ? 'XXX-XXX-XXXX' : 'e.g. 09XX XXX XXXX',
      icon: Icons.phone_outlined,
      prefixText: showCountryCode ? AppStrings.countryCode : null,
      controller: controller,
      focusNode: focusNode,
      validator: validator,
      autovalidateMode: autovalidateMode,
      keyboardType: TextInputType.phone,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      inputFormatters: showCountryCode
          ? AppInputFormatters.mobileWithCountryCode
          : AppInputFormatters.mobileFreeForm,
      autocorrect: false,
      enableSuggestions: false,
    );
  }
}
