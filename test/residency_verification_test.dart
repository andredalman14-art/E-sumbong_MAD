import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:baryolink_auth/services/auth_service.dart';
import 'package:baryolink_auth/services/residency_verification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aP1sAAAAASUVORK5CYII=');
  late FakeFirebaseFirestore database;
  late MockFirebaseAuth auth;
  late ResidencyVerificationService service;
  setUp(() {
    database = FakeFirebaseFirestore();
    auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'alice'));
    ResidentSession.instance.setAccount('alice', ResidentAccount.empty);
    service = ResidencyVerificationService(auth: auth, firestore: database);
  });
  tearDown(
      () => ResidentSession.instance.setAccount(null, ResidentAccount.empty));
  Future<void> submit() => service.submit(
      fullName: 'Alice Resident',
      contact: '09171234567',
      address: '123 Sample Street, Barangay Poblacion',
      documentType: 'Barangay ID',
      id: ResidencyId.fromBytes('id.png', bytes));

  test('uploads ID bytes privately and leaves residency pending', () async {
    await submit();
    final data =
        (await database.doc('users/alice/verificationRequests/current').get())
            .data()!;
    expect(data['idImage'], isA<Blob>());
    expect((data['idImage'] as Blob).bytes, bytes);
    expect(data['ownerId'], 'alice');
    expect(data['status'], 'Pending Review');
    expect(data.containsKey('purok'), isFalse);
    expect(data.containsKey('lengthOfResidence'), isFalse);
    expect(ResidentSession.instance.account.isVerified, isFalse);
    expect(
        (await database.doc('users/bob/verificationRequests/current').get())
            .exists,
        isFalse);
    await expectLater(submit(), throwsA(isA<AuthException>()));
  });
  test('allows a corrected ID only after rejection', () async {
    await submit();
    await database
        .doc('users/alice/verificationRequests/current')
        .update({'status': 'Rejected'});
    await submit();
    expect(
        (await database.doc('users/alice/verificationRequests/current').get())
            .data()!['status'],
        'Pending Review');
  });
  test('profile observes personnel decisions and a corrected submission',
      () async {
    final status = StreamIterator(service.watchStatus('alice'));
    addTearDown(status.cancel);
    Future<void> expectStatus(String? label) async {
      expect(await status.moveNext(), isTrue);
      expect(status.current, label);
    }

    final request = database.doc('users/alice/verificationRequests/current');
    await expectStatus(null);
    await submit();
    await expectStatus('Pending Review');
    await request.update({'status': 'Rejected'});
    await expectStatus('Rejected');
    await submit();
    await expectStatus('Pending Review');
    await request.update({'status': 'Approved'});
    await expectStatus('Approved');
  });
  test('rejects signed-out and switched sessions', () async {
    ResidentSession.instance.setAccount('bob', ResidentAccount.empty);
    await expectLater(submit(), throwsA(isA<AuthException>()));
    await auth.signOut();
    await expectLater(submit(), throwsA(isA<AuthException>()));
    expect((await database.collection('users').get()).docs, isEmpty);
  });
  test('rejects unsupported and oversized files', () {
    expect(
        () => ResidencyId.fromBytes(
            'id.pdf', Uint8List.fromList(utf8.encode('%PDF-document'))),
        throwsA(isA<AuthException>()));
    final oversized = Uint8List(ResidencyId.maxBytes + 1)
      ..setRange(0, bytes.length, bytes);
    expect(() => ResidencyId.fromBytes('large.png', oversized),
        throwsA(isA<AuthException>()));
  });
}
