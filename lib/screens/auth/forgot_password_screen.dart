import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/validators.dart';
import '../../services/auth_service.dart';
import '../../widgets/auth_app_bar.dart';
import '../../widgets/information_container.dart';
import '../../widgets/mobile_number_field.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/success_dialog.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    this.authService = const MockAuthService(),
  });

  final AuthService authService;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mobileController = TextEditingController();
  final _mobileFocus = FocusNode();

  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  bool _isLoading = false;

  @override
  void dispose() {
    _mobileController.dispose();
    _mobileFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() => _autovalidate = AutovalidateMode.onUserInteraction);

    if (!_formKey.currentState!.validate()) {
      _mobileFocus.requestFocus();
      return;
    }

    setState(() => _isLoading = true);
    try {
      await widget.authService.requestPasswordReset(
        mobileNumber:
            Validators.normalizePhilippineMobile(_mobileController.text) ?? '',
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      await SuccessDialog.show(
        context,
        title: 'Reset Request Submitted',
        message: 'Your password reset request has been simulated '
            'successfully. No actual SMS has been sent.',
        buttonLabel: 'Back to Login',
      );
      if (!mounted) return;
      Navigator.of(context).pop(); // back to the Login screen
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: const AuthAppBar(title: 'Forgot Password'),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          // Content stays near the top; the empty space below is intentional.
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: _ResetIcon(),
                ),
                const SizedBox(height: 18),
                Text('Reset your password', style: AppTextStyles.screenHeading),
                const SizedBox(height: 8),
                Text(
                  'Enter the mobile number linked to your resident account. '
                  "We'll simulate sending reset instructions.",
                  style: AppTextStyles.description,
                ),
                const SizedBox(height: 24),
                MobileNumberField(
                  label: 'Registered Mobile Number',
                  showCountryCode: false,
                  controller: _mobileController,
                  focusNode: _mobileFocus,
                  autovalidateMode: _autovalidate,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Send Reset Instructions',
                  isLoading: _isLoading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 16),
                const InformationContainer(
                  message:
                      'This is a UI prototype. No actual SMS or reset link '
                      'will be sent.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResetIcon extends StatelessWidget {
  const _ResetIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(16, 100, 67, 0.28),
            blurRadius: 24,
            spreadRadius: 2,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: const Icon(Icons.lock_outline, size: 28, color: AppColors.white),
    );
  }
}
