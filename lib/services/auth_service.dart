import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils/validators.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ResidentAccount {
  const ResidentAccount(
      {required this.firstName,
      required this.lastName,
      required this.mobileNumber,
      required this.address,
      this.purok = '',
      this.isVerified = false,
      this.profileImagePath});
  static const empty = ResidentAccount(
      firstName: '', lastName: '', mobileNumber: '', address: '');
  final String firstName, lastName, mobileNumber, address, purok;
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
        purok: json['purok'] as String? ?? '',
        isVerified: json['isVerified'] as bool? ?? false,
        profileImagePath: json['profileImagePath'] as String?,
      );
}

/// UI state only. Firestore authorization uses the Firebase Auth token, not this state.
class ResidentSession extends ChangeNotifier {
  ResidentSession._();
  static final instance = ResidentSession._();
  String? _userId;
  ResidentAccount _account = ResidentAccount.empty;
  String? get userId => _userId;
  ResidentAccount get account => _account;
  void setAccount(String? userId, ResidentAccount account) {
    _userId = userId;
    _account = userId == null ? ResidentAccount.empty : account;
    notifyListeners();
  }

  static String profileCacheKey(String uid) => 'resident_account_$uid';
  static String draftFileName(String uid) =>
      'baryolink_complaint_draft_${Uri.encodeComponent(uid)}.json';
  static String notificationSettingsKey(String uid) =>
      'resident_notifications_${Uri.encodeComponent(uid)}';
  static String readNotificationsKey(String uid) =>
      'resident_read_notifications_${Uri.encodeComponent(uid)}';
}

abstract class AuthService {
  Future<void> login({required String mobileNumber, required String password});
  Future<void> register(
      {required String firstName,
      required String lastName,
      required String mobileNumber,
      required String address,
      required String password});
  Future<void> requestPasswordReset({required String mobileNumber});
}

class ResidentAuthService implements AuthService {
  const ResidentAuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth,
        _firestore = firestore;
  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;
  FirebaseAuth get _identity => _auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _database => _firestore ?? FirebaseFirestore.instance;

  // Keep the mobile/password form using Firebase's password provider. This is
  // an internal login identifier, not a recovery email or verified phone number.
  static String loginIdentifier(String mobileNumber) {
    final normalized = Validators.normalizePhilippineMobile(mobileNumber);
    if (normalized == null) {
      throw const AuthException('Enter a valid mobile number.');
    }
    return '${normalized.substring(1)}@residents.e-sumbong.invalid';
  }

  Future<void> restoreSession() async {
    final user = _identity.currentUser;
    ResidentSession.instance.setAccount(null, ResidentAccount.empty);
    if (user == null) return;
    final preferences = await SharedPreferences.getInstance();
    final cached =
        preferences.getString(ResidentSession.profileCacheKey(user.uid));
    if (cached != null) {
      try {
        ResidentSession.instance.setAccount(
            user.uid,
            ResidentAccount.fromJson(
                jsonDecode(cached) as Map<String, dynamic>));
      } on FormatException {/* Ignore invalid caches. */}
    }
    try {
      await _loadProfile(user.uid);
    } on FirebaseException {
      if (_identity.currentUser?.uid == user.uid) {
        ResidentSession.instance
            .setAccount(user.uid, ResidentSession.instance.account);
      }
    } on AuthException {
      await signOut();
    }
  }

  Future<void> _loadProfile(String uid) async {
    final snapshot = await _database.collection('users').doc(uid).get();
    if (_identity.currentUser?.uid != uid) return;
    final data = snapshot.data();
    if (data == null) {
      throw const AuthException(
          'Your resident profile could not be found. Please contact the barangay office.');
    }
    final account = ResidentAccount.fromJson(data);
    await _cache(uid, account);
    if (_identity.currentUser?.uid == uid) {
      ResidentSession.instance.setAccount(uid, account);
    }
  }

  Future<void> _cache(String uid, ResidentAccount account) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
        ResidentSession.profileCacheKey(uid), jsonEncode(account.toJson()));
  }

  @override
  Future<void> login(
      {required String mobileNumber, required String password}) async {
    ResidentSession.instance.setAccount(null, ResidentAccount.empty);
    try {
      final credential = await _identity.signInWithEmailAndPassword(
          email: loginIdentifier(mobileNumber), password: password);
      await _loadProfile(credential.user!.uid);
    } on FirebaseException catch (error) {
      await signOut();
      throw AuthException(_message(error.code));
    } on AuthException {
      await signOut();
      rethrow;
    }
  }

  @override
  Future<void> register(
      {required String firstName,
      required String lastName,
      required String mobileNumber,
      required String address,
      required String password}) async {
    final phone = Validators.normalizePhilippineMobile(mobileNumber);
    if (phone == null) {
      throw const AuthException('Enter a valid mobile number.');
    }
    await signOut();
    User? created;
    try {
      final result = await _identity.createUserWithEmailAndPassword(
          email: loginIdentifier(phone), password: password);
      created = result.user!;
      final account = ResidentAccount(
          firstName: firstName,
          lastName: lastName,
          mobileNumber: phone,
          address: address);
      await _database.collection('users').doc(created.uid).set({
        ...account.toJson(),
        'phoneVerified': false,
        'createdAt': FieldValue.serverTimestamp()
      });
      await _cache(created.uid, account);
      await signOut();
    } on FirebaseException catch (error) {
      if (created != null) {
        try {
          await created.delete();
        } on FirebaseException {/* Keep the original failure. */}
      }
      await signOut();
      throw AuthException(_message(error.code));
    }
  }

  Future<void> saveProfile(ResidentAccount account) async {
    final uid = _identity.currentUser?.uid;
    if (uid == null || uid != ResidentSession.instance.userId) {
      throw const AuthException('Sign in to save your profile.');
    }
    try {
      final data = account.toJson()..remove('isVerified');
      await _database.collection('users').doc(uid).update(data);
      await _cache(uid, account);
      if (_identity.currentUser?.uid == uid) {
        ResidentSession.instance.setAccount(uid, account);
      }
    } on FirebaseException catch (error) {
      throw AuthException(_message(error.code));
    }
  }

  Future<void> signOut() async {
    ResidentSession.instance.setAccount(null, ResidentAccount.empty);
    await _identity.signOut();
  }

  @override
  Future<void> requestPasswordReset({required String mobileNumber}) async {
    throw const AuthException(
        'Please contact the barangay office for password recovery.');
  }

  static String _message(String code) => switch (code) {
        'email-already-in-use' ||
        'credential-already-in-use' =>
          'An account already exists for this mobile number.',
        'invalid-credential' ||
        'user-not-found' ||
        'wrong-password' =>
          'Incorrect mobile number or password.',
        'weak-password' =>
          'Choose a stronger password with at least 8 characters.',
        'operation-not-allowed' ||
        'configuration-not-found' =>
          'Registration is temporarily unavailable. Please try again later.',
        'network-request-failed' ||
        'unavailable' =>
          'Could not connect. Check your internet connection and try again.',
        'permission-denied' =>
          'Your account could not access its private data. Please contact the barangay office.',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        _ => 'The account request could not be completed. Please try again.',
      };
}
