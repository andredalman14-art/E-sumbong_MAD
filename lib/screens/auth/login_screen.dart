import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/validators.dart';
import '../../services/auth_service.dart';
import '../../widgets/labeled_checkbox.dart';
import '../../widgets/mobile_number_field.dart';
import '../../widgets/password_text_field.dart';
import '../../widgets/primary_button.dart';

/// How far the white card overlaps the green header.
const double _cardOverlap = 44;

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.authService = const ResidentAuthService(),
  });

  final AuthService authService;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mobileController = TextEditingController();
  final _passwordController = TextEditingController();
  final _mobileFocus = FocusNode();
  final _passwordFocus = FocusNode();

  AutovalidateMode _autovalidate = AutovalidateMode.disabled;
  bool _rememberMe = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _mobileController.dispose();
    _passwordController.dispose();
    _mobileFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() => _autovalidate = AutovalidateMode.onUserInteraction);

    if (!_formKey.currentState!.validate()) {
      if (Validators.mobile(_mobileController.text) != null) {
        _mobileFocus.requestFocus();
      } else {
        _passwordFocus.requestFocus();
      }
      return;
    }

    final mobile =
        Validators.normalizePhilippineMobile(_mobileController.text) ?? '';

    setState(() => _isLoading = true);
    try {
      await widget.authService.login(
        mobileNumber: mobile,
        password: _passwordController.text,
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.lightBackground,
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _LoginHeader(),
              // The card and footer are shifted up so the card overlaps the
              // green header and the page background shows through below it.
              Transform.translate(
                offset: const Offset(0, -_cardOverlap),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildCard(context),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                      child: Text(
                        AppStrings.footer,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.footer,
                      ),
                    ),
                    SizedBox(
                      height: 120 + MediaQuery.of(context).padding.bottom,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(8, 75, 53, 0.12),
              blurRadius: 32,
              offset: Offset(0, 14),
            ),
          ],
        ),
        // Material (not Container) so ink splashes paint above the white fill.
        child: Material(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MobileNumberField(
                    controller: _mobileController,
                    focusNode: _mobileFocus,
                    autovalidateMode: _autovalidate,
                    textInputAction: TextInputAction.next,
                    onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                  ),
                  const SizedBox(height: 16),
                  PasswordTextField(
                    label: 'Password',
                    hint: 'Enter your password',
                    controller: _passwordController,
                    focusNode: _passwordFocus,
                    validator: Validators.loginPassword,
                    autovalidateMode: _autovalidate,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: LabeledCheckbox(
                            value: _rememberMe,
                            onChanged: (v) => setState(() => _rememberMe = v),
                            label: Text(
                              'Remember me',
                              style: AppTextStyles.mutedSmall,
                            ),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context)
                            .pushNamed(AppRoutes.forgotPassword),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: AppTextStyles.link,
                        ),
                        child: const Text('Forgot password'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  PrimaryButton(
                    label: 'LOGIN',
                    isLoading: _isLoading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'New to ${AppStrings.appName}? ',
                          style: AppTextStyles.mutedSmall,
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context)
                              .pushNamed(AppRoutes.createAccount),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: AppTextStyles.link,
                          ),
                          child: const Text('Create an account'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Header
// -----------------------------------------------------------------------------

class _LoginHeader extends StatelessWidget {
  const _LoginHeader();

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.of(context).padding.top;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.dark],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: _HeaderDecorations()),
            SizedBox(
              width: double.infinity,
              child: Padding(
                // Bottom padding = gap above the card + the card overlap.
                padding: EdgeInsets.fromLTRB(24, topInset + 18, 24, 98),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _BrandLockup(),
                    const SizedBox(height: 46),
                    Text(
                      'RESIDENT PORTAL',
                      style: AppTextStyles.sectionLabel
                          .copyWith(color: AppColors.headerText),
                    ),
                    const SizedBox(height: 8),
                    Text('Welcome back', style: AppTextStyles.welcomeHeading),
                    const SizedBox(height: 8),
                    Text(
                      'Sign in to submit and track your barangay concerns.',
                      style: AppTextStyles.description
                          .copyWith(color: AppColors.headerText),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// App icon in a rounded white container with the wordmark beside it.
///
/// Uses the application icon beside the E-Sumbong wordmark.
/// the wordmark, drop the Text.rich below and show the image only.
class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.asset(
              'assets/images/crystal_violet_house_icon.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.home_work_outlined,
                color: AppColors.primary,
                size: 30,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text.rich(
            TextSpan(
              text: AppStrings.appName,
              style: AppTextStyles.wordmark.copyWith(
                color: Colors.white,
                fontSize: 22,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Translucent circles, curved lines and the faint barangay seal watermark.
class _HeaderDecorations extends StatelessWidget {
  const _HeaderDecorations();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _CirclesPainter()),
            Align(
              alignment: const Alignment(0.02, 0.6),
              child: Opacity(
                opacity: 0.14,
                child: Image.asset(
                  'assets/images/barangay_seal.png',
                  width: 180,
                  height: 180,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CirclesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = const Color.fromRGBO(255, 255, 255, 0.05);
    final stroke = Paint()
      ..color = const Color.fromRGBO(255, 255, 255, 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final big = Offset(size.width - 6, 36);
    canvas.drawCircle(big, 96, fill);
    canvas.drawCircle(big, 96, stroke);

    final small = Offset(size.width - 78, 142);
    canvas.drawCircle(small, 62, fill);
    canvas.drawCircle(small, 62, stroke);

    // Curved lines sweeping around the large circle.
    canvas.drawArc(
      Rect.fromCircle(center: big, radius: 130),
      math.pi * 0.55,
      math.pi * 0.5,
      false,
      stroke,
    );
    canvas.drawArc(
      Rect.fromCircle(center: big, radius: 160),
      math.pi * 0.6,
      math.pi * 0.4,
      false,
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
