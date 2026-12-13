import '../../widgets/location_picker.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/policy_content.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/input_formatters.dart';
import '../../core/utils/validators.dart';
import '../../services/auth_service.dart';
import '../../widgets/auth_app_bar.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/labeled_checkbox.dart';
import '../../widgets/mobile_number_field.dart';
import '../../widgets/password_text_field.dart';
import '../../widgets/policy_dialog.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/success_dialog.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({
    super.key,
    this.authService = const ResidentAuthService(),
  });

  final AuthService authService;

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  final _firstNameFocus = FocusNode();
  final _lastNameFocus = FocusNode();
  final _mobileFocus = FocusNode();
  final _addressFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  late final TapGestureRecognizer _termsTap = TapGestureRecognizer()
    ..onTap = () => PolicyDialog.show(context, PolicyType.terms);
  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()
    ..onTap = () => PolicyDialog.show(context, PolicyType.privacy);

  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  bool _acceptedTerms = false;
  bool _showAgreementError = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    for (final c in [
      _firstNameController,
      _lastNameController,
      _mobileController,
      _addressController,
      _passwordController,
      _confirmController,
    ]) {
      c.dispose();
    }
    for (final f in [
      _firstNameFocus,
      _lastNameFocus,
      _mobileFocus,
      _addressFocus,
      _passwordFocus,
      _confirmFocus,
    ]) {
      f.dispose();
    }
    super.dispose();
  }

  /// Moves focus (and therefore scroll position) to the first invalid field.
  void _focusFirstInvalid() {
    if (Validators.firstName(_firstNameController.text) != null) {
      _firstNameFocus.requestFocus();
    } else if (Validators.lastName(_lastNameController.text) != null) {
      _lastNameFocus.requestFocus();
    } else if (Validators.mobile(_mobileController.text) != null) {
      _mobileFocus.requestFocus();
    } else if (Validators.address(_addressController.text) != null) {
      _addressFocus.requestFocus();
    } else if (Validators.newPassword(_passwordController.text) != null) {
      _passwordFocus.requestFocus();
    } else {
      _confirmFocus.requestFocus();
    }
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() => _autovalidate = AutovalidateMode.onUserInteraction);

    final bool formValid = _formKey.currentState!.validate();
    if (!_acceptedTerms) {
      setState(() => _showAgreementError = true);
    }
    if (!formValid) {
      _focusFirstInvalid();
      return;
    }
    if (!_acceptedTerms) return;

    setState(() => _isLoading = true);
    try {
      await widget.authService.register(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          mobileNumber:
              Validators.normalizePhilippineMobile(_mobileController.text)!,
          address: _addressController.text.trim(),
          password: _passwordController.text);
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SuccessDialog.show(context,
          title: 'Account Created Successfully!',
          message: 'Your account is ready. Sign in to get started.',
          buttonLabel: 'Back to Login');
      if (mounted) Navigator.of(context).pop();
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Could not create your account. Please try again.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: const AuthAppBar(title: 'Create Account'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _BrandingRow(),
                const SizedBox(height: 26),
                Text('RESIDENT REGISTRATION',
                    style: AppTextStyles.sectionLabel),
                const SizedBox(height: 8),
                Text(
                  'Join ${AppStrings.appName}',
                  style: AppTextStyles.screenHeading,
                ),
                const SizedBox(height: 6),
                Text(
                  'Create your resident profile to access barangay complaint '
                  'services.',
                  style: AppTextStyles.description,
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  label: 'First Name',
                  hint: 'Enter your first name',
                  icon: Icons.person_outline,
                  controller: _firstNameController,
                  focusNode: _firstNameFocus,
                  validator: Validators.firstName,
                  autovalidateMode: _autovalidate,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  inputFormatters: AppInputFormatters.name,
                  onFieldSubmitted: (_) => _lastNameFocus.requestFocus(),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Last Name',
                  hint: 'Enter your last name',
                  icon: Icons.person_outline,
                  controller: _lastNameController,
                  focusNode: _lastNameFocus,
                  validator: Validators.lastName,
                  autovalidateMode: _autovalidate,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  inputFormatters: AppInputFormatters.name,
                  onFieldSubmitted: (_) => _mobileFocus.requestFocus(),
                ),
                const SizedBox(height: 14),
                MobileNumberField(
                  controller: _mobileController,
                  focusNode: _mobileFocus,
                  autovalidateMode: _autovalidate,
                  textInputAction: TextInputAction.next,
                  onFieldSubmitted: (_) => _addressFocus.requestFocus(),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Complete Address',
                  hint: 'House no., street, and purok',
                  icon: Icons.location_on_outlined,
                  controller: _addressController,
                  suffix: IconButton(icon: const Icon(Icons.map_outlined),
                    onPressed: () async {
                      final selected = await showDialog<IncidentLocation>(context: context,
                        builder: (_) => LocationPicker(searchQuery: _addressController.text));
                      if (mounted && selected != null) _addressController.text = selected.address;
                    }),
                  focusNode: _addressFocus,
                  validator: Validators.address,
                  autovalidateMode: _autovalidate,
                  keyboardType: TextInputType.streetAddress,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  inputFormatters: AppInputFormatters.address,
                  onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                ),
                const SizedBox(height: 14),
                PasswordTextField(
                  label: 'Create Password',
                  hint: 'At least 8 characters',
                  controller: _passwordController,
                  focusNode: _passwordFocus,
                  validator: Validators.newPassword,
                  autovalidateMode: _autovalidate,
                  textInputAction: TextInputAction.next,
                  onFieldSubmitted: (_) => _confirmFocus.requestFocus(),
                ),
                const SizedBox(height: 14),
                PasswordTextField(
                  label: 'Confirm Password',
                  hint: 'Enter your password again',
                  controller: _confirmController,
                  focusNode: _confirmFocus,
                  validator: Validators.confirmPassword(
                      () => _passwordController.text),
                  autovalidateMode: _autovalidate,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
                ),
                const SizedBox(height: 6),
                LabeledCheckbox(
                  value: _acceptedTerms,
                  alignTop: true,
                  onChanged: (v) => setState(() {
                    _acceptedTerms = v;
                    if (v) _showAgreementError = false;
                  }),
                  label: Text.rich(
                    TextSpan(
                      style: AppTextStyles.terms,
                      children: [
                        const TextSpan(text: 'I have read and accept the '),
                        TextSpan(
                          text: 'Terms and Agreement',
                          style: AppTextStyles.termsLink,
                          recognizer: _termsTap,
                        ),
                        const TextSpan(text: ' and '),
                        TextSpan(
                          text: 'Privacy Policy',
                          style: AppTextStyles.termsLink,
                          recognizer: _privacyTap,
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                  ),
                ),
                if (_showAgreementError && !_acceptedTerms)
                  Padding(
                    padding: const EdgeInsets.only(left: 30, bottom: 6),
                    child: Text(
                      Validators.agreementRequired,
                      style: AppTextStyles.error,
                    ),
                  ),
                const SizedBox(height: 6),
                PrimaryButton(
                  label: 'Create Account',
                  isLoading: _isLoading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandingRow extends StatelessWidget {
  const _BrandingRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.verified_user_outlined,
            size: 26,
            color: AppColors.white,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.barangayName.toUpperCase(),
                style: AppTextStyles.overline,
              ),
              const SizedBox(height: 2),
              Text(AppStrings.appName, style: AppTextStyles.brandName),
            ],
          ),
        ),
      ],
    );
  }
}
