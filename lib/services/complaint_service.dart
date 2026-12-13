import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

import 'dart:math';

import 'auth_service.dart';

class ComplaintService {
  ComplaintService({this.firestore, this.auth});

  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;

  FirebaseFirestore get _database => firestore ?? FirebaseFirestore.instance;
  FirebaseStorage get _storage => FirebaseStorage.instance;

  String _requireUserId() {
    final uid = (auth ?? FirebaseAuth.instance).currentUser?.uid;
    if (uid == null) {
      throw const AuthException('Sign in to access your complaints.');
    }
    return uid;
  }

  CollectionReference<Map<String, dynamic>> _complaints(String uid) =>
      _database.collection('users').doc(uid).collection('complaints');

  Future<List<Map<String, dynamic>>> uploadEvidence(
    String complaintId,
    List<Map<String, dynamic>> evidence,
  ) async {
    final uid = _requireUserId();
    final uploaded = <Map<String, dynamic>>[];
    for (var index = 0; index < evidence.length; index++) {
      final item = evidence[index];
      final localPath = item['path']?.toString() ?? '';
      final file = File(localPath);
      if (!await file.exists()) {
        throw const AuthException(
          'An evidence file is missing from this device. Remove it and attach it again.',
        );
      }
      final extension = localPath.contains('.')
          ? localPath.substring(localPath.lastIndexOf('.')).toLowerCase()
          : '';
      final type = item['type']?.toString() ?? 'file';
      final reference = _storage.ref(
        'users/$uid/complaints/$complaintId/evidence/$index-$type$extension',
      );
      await reference.putFile(
        file,
        SettableMetadata(contentType: _evidenceContentType(type, extension)),
      );
      uploaded.add({
        ...item,
        'storagePath': reference.fullPath,
        'fileName': file.uri.pathSegments.last,
      });
    }
    return uploaded;
  }

  String _evidenceContentType(String type, String extension) => switch (type) {
        'image' => extension == '.png' ? 'image/png' : 'image/jpeg',
        'video' => 'video/mp4',
        'audio' => 'audio/mp4',
        _ => 'application/octet-stream',
      };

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

  Stream<List<Map<String, dynamic>>> watchComplaints() {
    final uid = _requireUserId();
    return _complaints(uid)
        .orderBy('submittedAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {...doc.data(), 'id': doc.id})
              .toList(),
        );
  }

  Stream<Map<String, dynamic>?> watchCaseUpdates(String complaintId) {
    final uid = _requireUserId();
    return _complaints(uid).doc(complaintId).snapshots().map((snapshot) {
      final complaint = snapshot.data();
      if (complaint == null) return null;
      final personnel =
          (complaint['personnel'] as Map?)?.cast<String, dynamic>() ??
          const <String, dynamic>{};
      final completedTaskIds =
          (complaint['completedTaskIds'] as List? ?? const []).toSet();
      final tasks = (personnel['tasks'] as List? ?? const [])
          .whereType<Map>()
          .map((task) {
            final item = Map<String, dynamic>.from(task);
            if (completedTaskIds.contains(item['id'])) {
              item['status'] = 'Completed';
            }
            return item;
          })
          .toList();
      final messages =
          _mergeById(
            complaint['residentMessages'] as List? ?? const [],
            personnel['messages'] as List? ?? const [],
          )..sort(
            (left, right) =>
                '${left['date'] ?? ''}'.compareTo('${right['date'] ?? ''}'),
          );
      final requests = _mergeById(
        complaint['residentRequests'] as List? ??
            complaint['requests'] as List? ??
            const [],
        personnel['requests'] as List? ?? const [],
      );
      return {
        'status': complaint['status'] ?? '',
        'history': personnel['history'] ?? const [],
        'messages': messages,
        'requests': requests,
        'tasks': tasks,
      };
    });
  }

  Future<void> sendMessage(String complaintId, String text) async {
    final uid = _requireUserId();
    final message = text.trim();
    if (message.isEmpty || message.length > 2000) {
      throw ArgumentError('Messages must be between 1 and 2000 characters.');
    }
    final complaints = _complaints(uid);
    final complaint = complaints.doc(complaintId);
    await complaint.update({
      'residentMessages': FieldValue.arrayUnion([
        {
          'id': complaints.doc().id,
          'text': message,
          'role': 'resident',
          'date': DateTime.now().toUtc().toIso8601String(),
        },
      ]),
    });
  }

  Future<void> sendRequest(
    String complaintId,
    String type,
    String reason,
  ) async {
    final uid = _requireUserId();
    final details = reason.trim();
    if (details.isEmpty || details.length > 2000) {
      throw ArgumentError(
        'Request details must be between 1 and 2000 characters.',
      );
    }
    const requestTypes = {'Follow-up', 'Withdrawal', 'Mediation', 'Reopen'};
    if (!requestTypes.contains(type)) {
      throw ArgumentError('Choose a valid request type.');
    }
    final complaints = _complaints(uid);
    final complaint = complaints.doc(complaintId);
    await complaint.update({
      'residentRequests': FieldValue.arrayUnion([
        {
          'id': complaints.doc().id,
          'type': type,
          'reason': details,
          'status': 'Pending',
          'date': DateTime.now().toUtc().toIso8601String(),
        },
      ]),
    });
  }

  Future<void> completeTask(String complaintId, String taskId) async {
    final uid = _requireUserId();
    await _complaints(uid).doc(complaintId).update({
      'completedTaskIds': FieldValue.arrayUnion([taskId]),
    });
  }

  List<Map<String, dynamic>> _mergeById(
    List<dynamic> residentItems,
    List<dynamic> staffItems,
  ) {
    final itemsById = <String, Map<String, dynamic>>{};
    final itemsWithoutId = <Map<String, dynamic>>[];
    for (final value in [...residentItems, ...staffItems]) {
      if (value is! Map) continue;
      final item = Map<String, dynamic>.from(value);
      final id = '${item['id'] ?? ''}';
      if (id.isEmpty) {
        itemsWithoutId.add(item);
      } else {
        itemsById.update(
          id,
          (existing) => {...existing, ...item},
          ifAbsent: () => item,
        );
      }
    }
    return [...itemsWithoutId, ...itemsById.values];
  }
}
