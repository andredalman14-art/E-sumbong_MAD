import 'package:baryolink_auth/screens/home/dashboard.dart';
import 'package:baryolink_auth/services/complaint_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class _LegacyComplaints extends ComplaintService {
  @override
  Future<List<Map<String, dynamic>>> loadComplaints() async => [
        {
          'id': 'LEGACY-NOISE',
          'category': 'Other: it is very noisy\nFrequency: Every evening',
          'description': 'Karaoke is playing late at night.',
        },
        {
          'id': 'LEGACY-OTHER',
          'category': 'Other: Help obtaining a residency certificate',
          'description': 'I need help with a residency certificate.',
        },
      ];

  @override
  Stream<List<Map<String, dynamic>>> watchComplaints() =>
      Stream.fromFuture(loadComplaints());
}

void main() {
  testWidgets('home and complaint lists show categories for legacy AI entries',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        MaterialApp(home: Dashboard(complaintService: _LegacyComplaints())));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('LEGACY-OTHER'), 200);
    expect(find.text('Other'), findsOneWidget);
    expect(find.textContaining('Other:'), findsNothing);
    expect(find.textContaining('Frequency:'), findsNothing);

    await tester.tap(find.text('Complaints'));
    await tester.pumpAndSettle();
    expect(find.text('LEGACY-NOISE'), findsOneWidget);
    expect(find.text('Noise'), findsWidgets);
    expect(find.text('Other'), findsOneWidget);
    expect(find.textContaining('Other:'), findsNothing);
    expect(find.textContaining('Karaoke'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Other');
    await tester.pumpAndSettle();
    expect(find.text('LEGACY-OTHER'), findsOneWidget);
    expect(find.text('LEGACY-NOISE'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Noise');
    await tester.pumpAndSettle();
    expect(find.text('LEGACY-NOISE'), findsOneWidget);
    expect(find.text('LEGACY-OTHER'), findsNothing);
  });
}
