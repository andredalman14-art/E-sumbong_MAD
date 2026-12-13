import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';

import 'app.dart';
import 'screens/splash_screen.dart';
import 'services/app_language.dart';
import 'services/auth_service.dart';
import 'services/guided_assistant_ai.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SplashScreen(initialize: _initialize, child: BaryoLinkApp()));
}

Future<void> _initialize() async {
  await GuidedAssistantAi.loadEnvironment();
  await Firebase.initializeApp();
  await const ResidentAuthService().restoreSession();
  await AppLanguageController.instance.load();
}
