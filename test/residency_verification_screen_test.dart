import 'dart:io';
import 'package:baryolink_auth/screens/home/dashboard.dart';
import 'package:baryolink_auth/services/auth_service.dart';
import 'package:baryolink_auth/services/residency_verification_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'support/resident_fixture.dart';

class _Verification extends ResidencyVerificationService {
  bool fail = true;
  ResidencyId? received;
  @override
  Future<void> submit(
      {required String fullName,
      required String contact,
      required String address,
      required String documentType,
      required ResidencyId id}) async {
    if (fail) throw const AuthException('Upload failed. Please try again.');
    received = id;
  }
}

void main() {
  setUp(prepareResidentFixture);
  testWidgets(
      'requires a real ID selection and shows pending only after upload succeeds',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ResidentSession.instance.setAccount(
        'fixture-resident',
        const ResidentAccount(
            firstName: 'Test',
            lastName: 'Resident',
            mobileNumber: '+639171234567',
            address: '123 Sample Street, Barangay Poblacion'));
    final bytes = File('assets/images/baryolink_logo.png').readAsBytesSync();
    final service = _Verification();
    await tester.pumpWidget(MaterialApp(
        home: Dashboard(
            complaintService: FixtureComplaintService(),
            verificationService: service,
            pickVerificationImage: (_) async => XFile.fromData(bytes,
                name: 'resident-id.png', mimeType: 'image/png'))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verify Account'));
    await tester.pumpAndSettle();
    expect(find.text('Purok'), findsNothing);
    expect(find.text('Length of Residence'), findsNothing);
    await tester.ensureVisible(find.text('Continue to Document'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to Document'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue to Review'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to Review'));
    await tester.pumpAndSettle();
    expect(find.text('Select an ID type and add a photo of your ID.'),
        findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Select a document type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select a document type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Barangay ID'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add ID Photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add ID Photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose from Gallery'));
    await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(find.text('Replace ID Photo'), findsOneWidget,
        reason: find
            .byType(Text)
            .evaluate()
            .map((e) => (e.widget as Text).data)
            .join(' | '));
    await tester.ensureVisible(find.text('Continue to Review'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to Review'));
    await tester.pumpAndSettle();
    expect(find.text('Review Verification'), findsOneWidget);
    expect(find.text('Purok'), findsNothing);
    expect(find.text('Length of Residence'), findsNothing);
    final certification = find.text(
        'I confirm that the information and document provided are accurate and belong to me.');
    await tester.scrollUntilVisible(certification, 250, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(certification);
    await tester.ensureVisible(find.text('Submit for Verification'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit for Verification'));
    await tester.pumpAndSettle();
    expect(find.text('Upload failed. Please try again.'), findsOneWidget);
    expect(find.text('Pending Barangay Review'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    service.fail = false;
    await tester.tap(find.text('Submit for Verification'));
    await tester.pumpAndSettle();
    expect(service.received?.bytes, bytes);
    expect(find.text('Pending Barangay Review'), findsOneWidget);
    expect(find.text('Residency Verified!'), findsNothing);
  });
}
