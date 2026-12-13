import 'dart:convert';
import 'dart:io';
import 'package:baryolink_auth/screens/home/dashboard.dart';
import 'package:baryolink_auth/services/complaint_service.dart';
import 'package:baryolink_auth/services/auth_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TestPaths extends PathProviderPlatform {
  TestPaths(this.path);
  final String path;
  @override
  Future<String?> getApplicationDocumentsPath() async => path;
}

class CapturingComplaintService extends ComplaintService {
  String? savedDescription;
  String? savedCategory;
  @override
  Future<List<Map<String, dynamic>>> loadComplaints() async => [];

  @override
  Stream<List<Map<String, dynamic>>> watchComplaints() => const Stream.empty();

  @override
  Future<void> saveComplaint(
      {required String id,
      required String category,
      required String description,
      required String residentName,
      required String contactNumber,
      required String address,
      required String purok,
      required DateTime incidentDate,
      required String incidentTime,
      required String incidentLocation,
      required String status,
      required DateTime submittedAt,
      required Map<String, String> answers,
      required List<Map<String, dynamic>> evidence,
      Map<String, dynamic>? location}) async {
    savedDescription = description;
    savedCategory = category;
  }
}

void main() {
  for (final restoreLegacyDescription in [false, true]) {
    testWidgets(
        '${restoreLegacyDescription ? 'Restored' : 'Fresh'} Other description carries forward and saves only its latest edit',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      ResidentSession.instance
          .setAccount('description-test', ResidentAccount.empty);
      addTearDown(() =>
          ResidentSession.instance.setAccount(null, ResidentAccount.empty));
      final directory =
          Directory.systemTemp.createTempSync('description_regression_');
      final previousPaths = PathProviderPlatform.instance;
      PathProviderPlatform.instance = TestPaths(directory.path);
      addTearDown(() => PathProviderPlatform.instance = previousPaths);
      final photo = File('${directory.path}/evidence.png')
        ..writeAsBytesSync(base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aP1sAAAAASUVORK5CYII='));
      const original = 'The neighbors are doing karaoke late at night';
      const edited = 'The neighbors are singing karaoke late at night';
      File('${directory.path}/${ResidentSession.draftFileName('description-test')}')
          .writeAsStringSync(jsonEncode({
        if (restoreLegacyDescription) 'category': 'other',
        if (restoreLegacyDescription) 'otherComplaint': original,
        'fields': {
          'fullName': 'Test Resident',
          'contact': '09123456789',
          'address': 'Test address',
          'purok': 'Purok 4',
          'date': '2026-12-10',
          'time': '9:00 PM',
          'location': 'Test street',
          'people': '',
          'description': ''
        },
        'answers': {'otherImpact': 'The neighborhood'},
        'evidence': [
          {'path': photo.path, 'type': 'image', 'caption': 'Test attachment'}
        ]
      }));
      final service = CapturingComplaintService();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester
          .pumpWidget(MaterialApp(home: Dashboard(complaintService: service)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Complaints'));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('Create a new complaint'));
        await tester.pumpAndSettle();
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pumpAndSettle();
      if (!restoreLegacyDescription) {
        await tester.ensureVisible(find.text('Other'));
        await tester.tap(find.text('Other'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), original);
      }
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
          .onPressed!();
      await tester.pumpAndSettle();
      expect(find.text('STEP 2 OF 3'), findsOneWidget);
      final description = find.byWidgetPredicate((widget) =>
          widget is TextFormField && widget.controller?.text == original);
      expect(description, findsOneWidget);
      await tester.ensureVisible(description);
      await tester.enterText(description, edited);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
          edited);
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
          .onPressed!();
      await tester.pumpAndSettle();
      tester
          .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Review Complaint'))
          .onPressed!();
      await tester.pumpAndSettle();
      expect(find.text(edited), findsOneWidget);
      expect(find.text(original), findsNothing);
      tester
          .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Submit Complaint'))
          .onPressed!();
      await tester.pumpAndSettle();
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(find.text('STEP 2 OF 3'), findsNothing,
          reason:
              'Submit must return the draft, not navigate back within the form.');
      expect(service.savedDescription, edited);
      expect(service.savedDescription, isNot(contains(original)));
      expect(service.savedCategory, 'Noise');
      await tester.ensureVisible(find.text('Track My Complaint'));
      await tester.tap(find.text('Track My Complaint'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('View details').first);
      await tester.tap(find.text('View details').first);
      await tester.pumpAndSettle();
      expect(find.text(edited), findsOneWidget);
      expect(find.text(original), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
    });
  }
}
