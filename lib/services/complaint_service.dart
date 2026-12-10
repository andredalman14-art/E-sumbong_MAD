import 'package:cloud_firestore/cloud_firestore.dart';

class ComplaintService {
  ComplaintService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _database => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _complaints =>
      _database.collection('complaints');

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
    await _complaints.doc(id).set({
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
    final snapshot = await _complaints
        .orderBy('submittedAt', descending: true)
        .limit(100)
        .get();
    return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
  }
}
