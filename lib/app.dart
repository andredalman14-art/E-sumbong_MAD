import 'package:material_ui/material_ui.dart';

import 'core/constants/app_strings.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/create_account_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/dashboard.dart';
import 'services/auth_service.dart';

class BaryoLinkApp extends StatelessWidget {
  const BaryoLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Support system text scaling, but keep it within a range the design
      // can absorb without overlapping or overflowing.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: 0.9,
        maxScaleFactor: 1.3,
        child: child ?? const SizedBox.shrink(),
      ),
      initialRoute: ResidentSession.instance.userId == null
          ? AppRoutes.login
          : AppRoutes.home,
      routes: {
        AppRoutes.login: (_) => const LoginScreen(),
        AppRoutes.home: (_) => ResidentSession.instance.userId == null
            ? const LoginScreen()
            : const Dashboard(),
        AppRoutes.createAccount: (_) => const CreateAccountScreen(),
        AppRoutes.forgotPassword: (_) => const ForgotPasswordScreen(),
      },
    );
  }
}
