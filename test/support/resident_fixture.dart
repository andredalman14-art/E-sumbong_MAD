import 'dart:convert';
import 'dart:io';
import 'package:baryolink_auth/services/auth_service.dart';
import 'package:baryolink_auth/services/complaint_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FixturePaths extends PathProviderPlatform {
  FixturePaths(this.path);
  final String path;
  @override
  Future<String?> getApplicationDocumentsPath() async => path;
}

Future<void> prepareResidentFixture() async {
  SharedPreferences.setMockInitialValues({});
  ResidentSession.instance.setAccount(
      'fixture-resident',
      const ResidentAccount(
        firstName: 'Maria',
        lastName: 'L. Santos',
        mobileNumber: '09XX XXX XXXX',
        address: '124 Mabini Street, Barangay Poblacion',
        purok: 'Purok 4',
      ));
  final previous = PathProviderPlatform.instance;
  final directory = Directory.systemTemp.createTempSync('resident_fixture_');
  PathProviderPlatform.instance = FixturePaths(directory.path);
  final photo = File('${directory.path}/evidence.png')
    ..writeAsBytesSync(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aP1sAAAAASUVORK5CYII='));
  File('${directory.path}/${ResidentSession.draftFileName('fixture-resident')}')
      .writeAsStringSync(jsonEncode({
    'evidence': [
      {'path': photo.path, 'type': 'image'}
    ]
  }));
  addTearDown(() async {
    ResidentSession.instance.setAccount(null, ResidentAccount.empty);
    PathProviderPlatform.instance = previous;
    final resolved = directory.resolveSymbolicLinksSync();
    final tempRoot = Directory.systemTemp.resolveSymbolicLinksSync();
    if (!resolved.startsWith('$tempRoot${Platform.pathSeparator}')) {
      throw StateError('Fixture cleanup is outside the temporary directory.');
    }
    try {
      await directory.delete(recursive: true);
    } on FileSystemException {
      // Windows may retain an image handle until the test binding is disposed.
    }
  });
}

class FixtureComplaintService extends ComplaintService {
  @override
  Future<List<Map<String, dynamic>>> loadComplaints() async => [
        {'id': 'BC-2026-0001', 'category': 'Noise', 'status': 'Under Review'},
        {
          'id': 'BC-2026-0002',
          'category': 'Garbage / Cleanliness',
          'status': 'For Verification'
        },
        {
          'id': 'BC-2026-0003',
          'category': 'Property Disputes',
          'status': 'Resolved'
        },
        {'id': 'BC-2026-0004', 'category': 'Safety', 'status': 'Resolved'},
      ];
  @override
  Stream<List<Map<String, dynamic>>> watchComplaints() =>
      Stream.fromFuture(loadComplaints());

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
      Map<String, dynamic>? location}) async {}
}
