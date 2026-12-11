import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';

import 'auth_service.dart';

class ComplaintService {
  ComplaintService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore,
        _auth = auth;

  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;

  FirebaseFirestore get _database => _firestore ?? FirebaseFirestore.instance;

  String _requireUserId() {
    final uid = (_auth ?? FirebaseAuth.instance).currentUser?.uid;
    if (uid == null) {
      throw const AuthException('Sign in to access your complaints.');
    }
    return uid;
  }

  CollectionReference<Map<String, dynamic>> _complaints(String uid) =>
      _database.collection('users').doc(uid).collection('complaints');

  static String newReferenceNumber(DateTime date) =>
      'BC-${date.year}-${date.millisecondsSinceEpoch.toRadixString(36).toUpperCase()}${Random.secure().nextInt(1679616).toRadixString(36).padLeft(4, '0').toUpperCase()}';

  Future<void> saveComplaint({
    required String id,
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
    Map<String, dynamic>? location,
  }) async {
    final uid = _requireUserId();
    await _complaints(uid).doc(id).set({
      'ownerId': uid,
      'referenceNumber': id,
      'category': category,
      'description': description,
      'resident': {
        'name': residentName,
        'contactNumber': contactNumber,
        'address': address,
        'purok': purok,
      },
      'incident': {
        'date': Timestamp.fromDate(incidentDate),
        'time': incidentTime,
        'location': incidentLocation,
        ...?location,
      },
      'answers': answers,
      'evidence': evidence,
      'status': status,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<Map<String, dynamic>>> loadComplaints() async {
    final uid = _requireUserId();
    final snapshot = await _complaints(uid)
        .orderBy('submittedAt', descending: true)
        .limit(100)
        .get();
    return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
  }
}
