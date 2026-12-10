import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thrown by an [AuthService] when a request fails. The screens show
/// [message] to the user.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ResidentAccount {
  const ResidentAccount({
    required this.firstName,
    required this.lastName,
    required this.mobileNumber,
    required this.address,
    this.purok = 'Purok 4',
    this.isVerified = true,
    this.profileImagePath,
  });

  final String firstName;
  final String lastName;
  final String mobileNumber;
  final String address;
  final String purok;
  final bool isVerified;
  final String? profileImagePath;

  String get fullName => '$firstName $lastName'.trim();

  Map<String, dynamic> toJson() => {
        'firstName': firstName,
        'lastName': lastName,
        'mobileNumber': mobileNumber,
        'address': address,
        'purok': purok,
        'isVerified': isVerified,
        'profileImagePath': profileImagePath,
      };

  factory ResidentAccount.fromJson(Map<String, dynamic> json) =>
      ResidentAccount(
        firstName: json['firstName'] as String? ?? '',
        lastName: json['lastName'] as String? ?? '',
        mobileNumber: json['mobileNumber'] as String? ?? '',
        address: json['address'] as String? ?? '',
        purok: json['purok'] as String? ?? 'Purok 4',
        isVerified: json['isVerified'] as bool? ?? true,
        profileImagePath: json['profileImagePath'] as String?,
      );
}

/// Boundary between the UI and a future backend. Swap [MockAuthService] for a
/// real implementation (REST, Supabase, etc.) without touching the screens.
abstract class AuthService {
  Future<void> login({
    required String mobileNumber,
    required String password,
  });

  Future<void> register({
    required String firstName,
    required String lastName,
    required String mobileNumber,
    required String address,
    required String password,
  });

  Future<void> requestPasswordReset({required String mobileNumber});
}

/// Prototype implementation: waits briefly and succeeds. Nothing is sent,
/// stored, or verified.
class MockAuthService implements AuthService {
  const MockAuthService();

  static const _accountKey = 'resident_account';

  static ResidentAccount currentAccount = const ResidentAccount(
    firstName: 'Maria',
    lastName: 'L. Santos',
    mobileNumber: '09XX XXX XXXX',
    address: '124 Mabini Street, Barangay Poblacion',
  );

  static Future<void> loadCurrentAccount() async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_accountKey);
    if (encoded == null || encoded.isEmpty) return;

    try {
      final decoded = jsonDecode(encoded);
      if (decoded is Map<String, dynamic>) {
        currentAccount = ResidentAccount.fromJson(decoded);
      }
    } on FormatException {
      // Ignore invalid legacy data and keep the safe default account.
    }
  }

  static Future<void> persistCurrentAccount() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
        _accountKey, jsonEncode(currentAccount.toJson()));
  }

  static const Duration _latency = Duration(milliseconds: 1200);

  @override
  Future<void> login({
    required String mobileNumber,
    required String password,
  }) =>
      Future<void>.delayed(_latency);

  @override
  Future<void> register({
    required String firstName,
    required String lastName,
    required String mobileNumber,
    required String address,
    required String password,
  }) async {
    await Future<void>.delayed(_latency);
    currentAccount = ResidentAccount(
      firstName: firstName,
      lastName: lastName,
      mobileNumber: mobileNumber,
      address: address,
    );
    await persistCurrentAccount();
  }

  @override
  Future<void> requestPasswordReset({required String mobileNumber}) =>
      Future<void>.delayed(_latency);
}
