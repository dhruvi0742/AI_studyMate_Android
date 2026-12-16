import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  String get baseUrl => ApiConfig.baseUrl;

  // MongoDB user data returned by backend after login.
  Map<String, dynamic>? lastSyncedUserData;

  // ============================================================
  // FIREBASE TO MONGODB SYNCHRONIZATION
  // ============================================================

  Future<Map<String, dynamic>> syncUserWithMongoDB(User user) async {
    lastSyncedUserData = null;

    try {
      final idToken = await user.getIdToken(true);

      if (idToken == null || idToken.isEmpty) {
        throw Exception('Firebase ID token is missing.');
      }

      final uri = Uri.parse('$baseUrl/api/auth/sync');

      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'idToken': idToken}),
          )
          .timeout(const Duration(seconds: 30));

      Map<String, dynamic> data;

      try {
        final decoded = jsonDecode(response.body);
        data = Map<String, dynamic>.from(decoded);
      } catch (_) {
        throw Exception(
          'Invalid response from backend: ${response.statusCode}',
        );
      }

      if (response.statusCode == 200 && data['success'] == true) {
        final userData = Map<String, dynamic>.from(data['user'] ?? {});

        lastSyncedUserData = userData;

        print('================================');
        print('MongoDB Sync Successful');
        print('UID: ${user.uid}');
        print('Email: ${user.email}');
        print('Role: ${userData['role']}');
        print('Active: ${userData['isActive']}');
        print('Provider: ${userData['provider']}');
        print('================================');

        return userData;
      }

      throw Exception(data['message'] ?? 'MongoDB synchronization failed.');
    } catch (e) {
      print('MongoDB Sync Error: $e');
      rethrow;
    }
  }

  // Sign out if backend synchronization or account verification fails.
  Future<Map<String, dynamic>> _syncOrSignOut(User user) async {
    try {
      return await syncUserWithMongoDB(user);
    } catch (e) {
      await _auth.signOut();
      lastSyncedUserData = null;
      rethrow;
    }
  }

  // ============================================================
  // EMAIL REGISTRATION
  // ============================================================

  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Firebase registration failed.');
    }

    await user.updateDisplayName(name.trim());
    await user.reload();

    final updatedUser = _auth.currentUser;

    if (updatedUser == null) {
      throw Exception('Unable to retrieve registered user.');
    }

    await updatedUser.sendEmailVerification();

    await _syncOrSignOut(updatedUser);

    return credential;
  }

  // ============================================================
  // EMAIL LOGIN
  // ============================================================

  Future<UserCredential> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Email login failed.');
    }

    await _syncOrSignOut(user);

    return credential;
  }

  // ============================================================
  // FORGOT PASSWORD
  // ============================================================

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // ============================================================
  // RESEND VERIFICATION EMAIL
  // ============================================================

  Future<void> sendVerificationEmail() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    await user.sendEmailVerification();
  }

  // ============================================================
  // GOOGLE SIGN IN
  // ============================================================

  Future<UserCredential> signInWithGoogle() async {
    await GoogleSignIn.instance.initialize();

    final googleUser = await GoogleSignIn.instance.authenticate();

    final googleAuth = googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );

    final result = await _auth.signInWithCredential(credential);

    final user = result.user;

    if (user == null) {
      throw Exception('Google authentication failed.');
    }

    await _syncOrSignOut(user);

    return result;
  }

  // ============================================================
  // PHONE OTP REQUEST
  // ============================================================

  Future<void> verifyPhoneNumber({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(String message) onError,
    required void Function(UserCredential credential) onVerified,
  }) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            final result = await _auth.signInWithCredential(credential);

            if (result.user == null) {
              throw Exception('Phone authentication failed.');
            }

            await _syncOrSignOut(result.user!);

            onVerified(result);
          } catch (e) {
            onError(e.toString());
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          onError(e.message ?? 'Phone verification failed.');
        },
        codeSent: (String verificationId, int? resendToken) {
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } catch (e) {
      onError(e.toString());
    }
  }

  // ============================================================
  // VERIFY OTP
  // ============================================================

  Future<UserCredential> verifyOTP({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );

    final result = await _auth.signInWithCredential(credential);

    final user = result.user;

    if (user == null) {
      throw Exception('Phone OTP authentication failed.');
    }

    await _syncOrSignOut(user);

    return result;
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> logout() async {
    lastSyncedUserData = null;
    await _auth.signOut();
  }
}
