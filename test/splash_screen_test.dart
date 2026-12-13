import 'dart:async';

import 'package:baryolink_auth/screens/splash_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('startup waits for both branding and initialization',
      (tester) async {
    for (final slowStartup in [false, true]) {
      final ready = Completer<void>();
      await tester.pumpWidget(SplashScreen(
        key: UniqueKey(),
        initialize: () => ready.future,
        child: const MaterialApp(home: Text('Destination')),
      ));
      await tester.pump(const Duration(seconds: 1));
      if (!slowStartup) ready.complete();
      await tester.pump();
      expect(find.text('Destination'), findsNothing);

      await tester.pump(const Duration(seconds: 1));
      if (slowStartup) {
        expect(find.text('Destination'), findsNothing);
        ready.complete();
      }
      await tester.pumpAndSettle();
      expect(find.text('Destination'), findsOneWidget);
      expect(find.bySemanticsLabel('E-Sumbong'), findsNothing);
    }
  });
}
