import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:baryolink_auth/screens/home/dashboard.dart';
import 'package:baryolink_auth/services/auth_service.dart';
import 'package:baryolink_auth/services/complaint_service.dart';
import 'package:baryolink_auth/services/app_language.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'support/resident_fixture.dart';

const _alice = ResidentAccount(
    firstName: 'Alice',
    lastName: 'Resident',
    mobileNumber: '+639171234567',
    address: 'Alice address');
const _bob = ResidentAccount(
    firstName: 'Bob',
    lastName: 'Resident',
    mobileNumber: '+639181234567',
    address: 'Bob address');

Future<void> _save(ComplaintService service, String text) =>
    service.saveComplaint(
      id: 'BC-TEST',
      category: 'Noise',
      description: text,
      residentName: 'Resident',
      contactNumber: '+639171234567',
      address: 'Address',
      purok: 'Purok 1',
      incidentDate: DateTime(2026, 12, 11),
      incidentTime: '9 PM',
      incidentLocation: 'Main street',
      status: 'Under Review',
      submittedAt: DateTime(2026, 12, 11),
      answers: {},
      evidence: [],
    );

class _DelayedComplaints extends ComplaintService {
  final requests = <String?, Completer<List<Map<String, dynamic>>>>{};
  @override
  Future<List<Map<String, dynamic>>> loadComplaints() =>
      (requests[ResidentSession.instance.userId] = Completer()).future;

  @override
  Stream<List<Map<String, dynamic>>> watchComplaints() => const Stream.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'resident_account': jsonEncode(_alice.toJson()),
    });
    ResidentSession.instance.setAccount(null, ResidentAccount.empty);
  });
  tearDown(
      () => ResidentSession.instance.setAccount(null, ResidentAccount.empty));

  test('each registered account reloads only its own profile and complaints',
      () async {
    final auth = MockFirebaseAuth();
    final database = FakeFirebaseFirestore();
    final accounts = ResidentAuthService(auth: auth, firestore: database);
    final complaints = ComplaintService(auth: auth, firestore: database);
    await database
        .collection('complaints')
        .doc('LEGACY')
        .set({'description': 'Shared old data'});

    Future<String> register(ResidentAccount account) async {
      auth.mockUser = MockUser(
          uid: account.mobileNumber, phoneNumber: account.mobileNumber);
      await accounts.register(
          firstName: account.firstName,
          lastName: account.lastName,
          mobileNumber: account.mobileNumber,
          address: account.address,
          password: 'test-password');
      final users = await database.collection('users').get();
      final uid = users.docs
          .singleWhere(
              (doc) => doc.data()['mobileNumber'] == account.mobileNumber)
          .id;
      expect(auth.currentUser, isNull);
      expect(ResidentSession.instance.userId, isNull);
      return uid;
    }

    Future<void> login(String uid, ResidentAccount account) async {
      auth.mockUser = MockUser(
          uid: uid,
          email: ResidentAuthService.loginIdentifier(account.mobileNumber));
      await accounts.login(
          mobileNumber: account.mobileNumber, password: 'test-password');
    }

    final aliceId = await register(_alice);
    await login(aliceId, _alice);
    await _save(complaints, 'Alice complaint');
    final bobId = await register(_bob);
    expect(bobId, isNot(aliceId));
    await login(bobId, _bob);
    expect(ResidentSession.instance.account.fullName, 'Bob Resident');
    expect(ResidentSession.instance.account.isVerified, isFalse);
    expect(await complaints.loadComplaints(), isEmpty);
    await _save(complaints, 'Bob complaint');
    expect((await complaints.loadComplaints()).single['description'],
        'Bob complaint');
    await accounts.signOut();
    expect(ResidentSession.instance.account.fullName, isEmpty);
    await expectLater(
        complaints.loadComplaints(), throwsA(isA<AuthException>()));
    await expectLater(
        _save(complaints, 'Signed out'), throwsA(isA<AuthException>()));

    await login(aliceId, _alice);
    expect(ResidentSession.instance.account.address, 'Alice address');
    expect((await complaints.loadComplaints()).single['description'],
        'Alice complaint');
    expect(
        (await database.doc('users/$aliceId/complaints/BC-TEST').get())
            .data()!['ownerId'],
        aliceId);
    expect(
        (await database.doc('users/$bobId/complaints/BC-TEST').get())
            .data()!['ownerId'],
        bobId);
  });

  test('profile caches and draft files use distinct account identifiers', () {
    expect(ResidentSession.profileCacheKey('alice'),
        isNot(ResidentSession.profileCacheKey('bob')));
    expect(ResidentSession.draftFileName('alice'),
        isNot(ResidentSession.draftFileName('bob')));
    expect(ResidentSession.draftFileName('bob'),
        isNot('baryolink_complaint_draft.json'));
  });

  test('signed-out startup ignores the previous globally cached account',
      () async {
    final service = ResidentAuthService(
        auth: MockFirebaseAuth(), firestore: FakeFirebaseFirestore());
    await service.restoreSession();
    expect(ResidentSession.instance.userId, isNull);
    expect(ResidentSession.instance.account.fullName, isEmpty);
  });

  testWidgets(
      'new dashboard is empty and ignores a previous account late response',
      (tester) async {
    ResidentSession.instance.setAccount('alice', _alice);
    final service = _DelayedComplaints();
    await tester
        .pumpWidget(MaterialApp(home: Dashboard(complaintService: service)));
    await tester.pumpAndSettle();
    expect(find.text('BC-2026-0001'), findsNothing);
    ResidentSession.instance.setAccount('bob', _bob);
    await tester.pumpAndSettle();
    service.requests['bob']!.complete([]);
    service.requests['alice']!.complete([
      {'id': 'ALICE-PRIVATE', 'category': 'Noise'}
    ]);
    await tester.pumpAndSettle();
    expect(find.text('ALICE-PRIVATE'), findsNothing);
    expect(find.textContaining('Hello, Bob'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('language preferences return only for the account that saved them',
      () async {
    ResidentSession.instance.setAccount('language-alice', _alice);
    await AppLanguageController.instance.load();
    await AppLanguageController.instance.setLanguage(AppLanguage.tagalog);
    ResidentSession.instance.setAccount('language-bob', _bob);
    await AppLanguageController.instance.load();
    expect(AppLanguageController.instance.current, AppLanguage.english);
    ResidentSession.instance.setAccount('language-alice', _alice);
    await AppLanguageController.instance.load();
    expect(AppLanguageController.instance.current, AppLanguage.tagalog);
  });

  testWidgets('a new account cannot restore another account or global draft',
      (tester) async {
    final directory = Directory.systemTemp.createTempSync('isolated_drafts_');
    final previous = PathProviderPlatform.instance;
    PathProviderPlatform.instance = FixturePaths(directory.path);
    addTearDown(() => PathProviderPlatform.instance = previous);
    final draft = jsonEncode({
      'category': 'other',
      'fields': {'description': 'Alice private description'}
    });
    File('${directory.path}/${ResidentSession.draftFileName('alice')}')
        .writeAsStringSync(draft);
    File('${directory.path}/baryolink_complaint_draft.json')
        .writeAsStringSync(draft);
    ResidentSession.instance.setAccount('bob', _bob);
    await tester.pumpWidget(
        MaterialApp(home: Dashboard(complaintService: _DelayedComplaints())));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complaints'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Create a new complaint'));
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Other'));
    await tester.tap(find.text('Other'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty);
    expect(find.text('Alice private description'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
