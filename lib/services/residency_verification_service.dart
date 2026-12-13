import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/utils/validators.dart';
import 'auth_service.dart';

class ResidencyId {
  const ResidencyId(
      {required this.name, required this.bytes, required this.contentType});
  final String name, contentType;
  final Uint8List bytes;
  static const maxBytes = 700000;

  factory ResidencyId.fromBytes(String name, Uint8List bytes) {
    final jpeg = bytes.length > 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    final png = bytes.length > 8 &&
        bytes[0] == 137 &&
        bytes[1] == 80 &&
        bytes[2] == 78 &&
        bytes[3] == 71;
    if (!jpeg && !png) {
      throw const AuthException('Choose a JPG or PNG photo of your ID.');
    }
    if (bytes.length > maxBytes) {
      throw const AuthException(
          'This photo is too large. Take a closer, smaller photo of your ID (maximum 700 KB).');
    }
    return ResidencyId(
        name: name,
        bytes: bytes,
        contentType: jpeg ? 'image/jpeg' : 'image/png');
  }
}

class ResidencyVerificationService {
  ResidencyVerificationService(
      {FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth,
        _firestore = firestore;
  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  Stream<String?> watchStatus(String uid) async* {
    if ((_auth ?? FirebaseAuth.instance).currentUser?.uid != uid) return;
    yield* (_firestore ?? FirebaseFirestore.instance)
        .doc('users/$uid/verificationRequests/current')
        .snapshots()
        .map((snapshot) => snapshot.data()?['status'] as String?);
  }

  Future<void> submit(
      {required String fullName,
      required String contact,
      required String address,
      required String documentType,
      required ResidencyId id}) async {
    final uid = (_auth ?? FirebaseAuth.instance).currentUser?.uid;
    if (uid == null || uid != ResidentSession.instance.userId) {
      throw const AuthException('Sign in to submit your ID for verification.');
    }
    final phone = Validators.normalizePhilippineMobile(contact);
    if (fullName.trim().isEmpty ||
        phone == null ||
        Validators.address(address) != null ||
        documentType.isEmpty) {
      throw const AuthException(
          'Enter your full name, valid contact number, and complete residential address.');
    }
    final checked = ResidencyId.fromBytes(id.name, id.bytes);
    final reference = (_firestore ?? FirebaseFirestore.instance)
        .collection('users')
        .doc(uid)
        .collection('verificationRequests')
        .doc('current');
    try {
      await reference.firestore.runTransaction((transaction) async {
        final existing = await transaction.get(reference);
        if (existing.exists && existing.data()?['status'] != 'Rejected') {
          throw const AuthException(
              'You already have a verification request. Please wait for barangay review.');
        }
        transaction.set(reference, {
          'ownerId': uid,
          'fullName': fullName.trim(),
          'contact': phone,
          'address': address.trim(),
          'documentType': documentType,
          'fileName': checked.name,
          'contentType': checked.contentType,
          'idImage': Blob(checked.bytes),
          'status': 'Pending Review',
          'certified': true,
          'submittedAt': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException {
      throw const AuthException(
          'Your ID could not be uploaded. Check your connection and try again.');
    }
  }
}
