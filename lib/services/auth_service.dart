import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthResult {
  final bool isSuccess;
  final User? user;
  final String? errorMessage;

  const AuthResult.success([this.user])
      : isSuccess = true,
        errorMessage = null;

  const AuthResult.failure(this.errorMessage)
      : isSuccess = false,
        user = null;
}

class AuthService {
  AuthService._internal();
  static final AuthService instance = AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Validates email format using standard regex.
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email.trim());
  }

  /// Registers a new farmer user using Firebase Authentication and saves profile in Cloud Firestore.
  /// Passwords are NEVER saved in Firestore.
  Future<AuthResult> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
    String? country,
    String? state,
    String? city,
    String? address,
  }) async {
    // 1. Validation
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();

    if (trimmedName.isEmpty) {
      return const AuthResult.failure('Please enter your full name.');
    }
    if (trimmedEmail.isEmpty) {
      return const AuthResult.failure('Please enter your email address.');
    }
    if (!isValidEmail(trimmedEmail)) {
      return const AuthResult.failure('Please enter a valid email address.');
    }
    if (password.isEmpty) {
      return const AuthResult.failure('Please enter a password.');
    }
    if (password.length < 6) {
      return const AuthResult.failure(
        'Password must be at least 6 characters long.',
      );
    }
    if (confirmPassword.isEmpty) {
      return const AuthResult.failure('Please confirm your password.');
    }
    if (password != confirmPassword) {
      return const AuthResult.failure('Passwords do not match.');
    }

    try {
      // 2. Create user with Firebase Authentication
      final UserCredential credential =
          await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      final User? user = credential.user;
      if (user == null) {
        return const AuthResult.failure('User registration failed.');
      }

      // Update user display name in Firebase Auth
      await user.updateDisplayName(trimmedName);

      // 3. Save user profile in Cloud Firestore 'users' collection with UID as document ID
      // NOTE: Password is NEVER stored in Firestore.
      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': trimmedName,
        'email': trimmedEmail.toLowerCase(),
        'country': country?.trim() ?? '',
        'state': state?.trim() ?? '',
        'city': city?.trim() ?? '',
        'address': address?.trim() ?? '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return AuthResult.success(user);
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthException during registration: ${e.code} - ${e.message}');
      final friendly = _mapAuthErrorMessage(e.code, isRegister: true);
      final details = e.message != null && e.message!.isNotEmpty ? ' (${e.message})' : ' [${e.code}]';
      return AuthResult.failure(
        e.code == 'default' ? '$friendly$details' : (e.message != null && e.message!.isNotEmpty ? e.message! : friendly),
      );
    } on FirebaseException catch (e) {
      debugPrint('FirebaseException during registration: ${e.code} - ${e.message}');
      return AuthResult.failure('Database error: ${e.message ?? e.code}');
    } catch (e) {
      debugPrint('Registration exception: $e');
      return AuthResult.failure('Error: $e');
    }
  }

  /// Logs in an existing user with Email and Password using FirebaseAuth.
  Future<AuthResult> loginWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();

    if (trimmedEmail.isEmpty) {
      return const AuthResult.failure('Please enter your email address.');
    }
    if (!isValidEmail(trimmedEmail)) {
      return const AuthResult.failure('Please enter a valid email address.');
    }
    if (password.isEmpty) {
      return const AuthResult.failure('Please enter your password.');
    }

    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );

      return AuthResult.success(credential.user);
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthException during login: ${e.code} - ${e.message}');
      final friendly = _mapAuthErrorMessage(e.code, isRegister: false);
      return AuthResult.failure(
        e.message != null && e.message!.isNotEmpty ? e.message! : friendly,
      );
    } catch (e) {
      debugPrint('Login exception: $e');
      return AuthResult.failure('An unexpected error occurred. Please try again.');
    }
  }

  /// Signs out current user from Firebase.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Securely updates user password using Firebase Authentication.
  /// Requires re-authentication with current password for security.
  /// NOTE: Passwords are NEVER saved in Firestore.
  Future<AuthResult> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      return const AuthResult.failure(
        'No active session found. Please login again.',
      );
    }

    if (currentPassword.isEmpty) {
      return const AuthResult.failure('Please enter your current password.');
    }
    if (newPassword.isEmpty) {
      return const AuthResult.failure('Please enter a new password.');
    }
    if (newPassword.length < 6) {
      return const AuthResult.failure(
        'New password must be at least 6 characters long.',
      );
    }
    if (confirmPassword.isEmpty) {
      return const AuthResult.failure('Please confirm your new password.');
    }
    if (newPassword != confirmPassword) {
      return const AuthResult.failure('New passwords do not match.');
    }
    if (currentPassword == newPassword) {
      return const AuthResult.failure(
        'New password must be different from current password.',
      );
    }

    try {
      // 1. Re-authenticate user with current password
      final AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);

      // 2. Update password in Firebase Authentication
      await user.updatePassword(newPassword);

      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthException during changePassword: ${e.code} - ${e.message}');
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return const AuthResult.failure(
          'Current password is incorrect. Please check and try again.',
        );
      } else if (e.code == 'weak-password') {
        return const AuthResult.failure(
          'New password is too weak. Please use at least 6 characters.',
        );
      } else if (e.code == 'requires-recent-login') {
        return const AuthResult.failure(
          'For security, please log out and log back in before changing your password.',
        );
      }
      return AuthResult.failure(e.message ?? 'Failed to change password. Please try again.');
    } catch (e) {
      debugPrint('Change password error: $e');
      return AuthResult.failure('An unexpected error occurred. Please try again.');
    }
  }

  /// Maps Firebase Auth error codes to user-friendly, meaningful error messages.
  static String _mapAuthErrorMessage(String code, {required bool isRegister}) {
    switch (code) {
      case 'user-not-found':
        return 'No registered account found with this email. Please register first.';
      case 'wrong-password':
        return 'Incorrect password. Please verify and try again.';
      case 'invalid-credential':
        return 'Invalid email or password. Please verify your credentials.';
      case 'invalid-email':
        return 'The email address is invalid or poorly formatted.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      case 'email-already-in-use':
        return 'An account already exists with this email address. Please login.';
      case 'weak-password':
        return 'The password is too weak. Please use at least 6 characters.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled in Firebase Console. Please enable it under Authentication > Sign-in method.';
      case 'too-many-requests':
        return 'Too many unsuccessful attempts. Access temporarily blocked for security. Please try again later.';
      case 'network-request-failed':
        return 'Network connection failed. Please check your internet connectivity.';
      default:
        return isRegister
            ? 'Registration failed. Please check your details and try again.'
            : 'Login failed. Please check your credentials and try again.';
    }
  }
}
