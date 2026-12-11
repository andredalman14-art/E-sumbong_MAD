import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'app.dart';
import 'services/app_language.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await const ResidentAuthService().restoreSession();
  await AppLanguageController.instance.load();
  runApp(const BaryoLinkApp());
}
