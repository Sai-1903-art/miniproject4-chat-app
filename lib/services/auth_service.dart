import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';

/// Custom exception carrying error code and user-friendly authentication error messages.
class AuthException implements Exception {
  const AuthException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => code != null ? '[$code] $message' : message;
}

/// Handles Firebase Authentication and user profile persistence in Firestore.
class AuthService {
  AuthService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _auth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  static const Duration _requestTimeout = Duration(seconds: 15);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  /// Emits authentication state changes from Firebase Auth.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Returns the currently authenticated Firebase user, if any.
  User? get currentUser => _auth.currentUser;

  /// Registers a new user with email/password and creates their `users/{uid}` doc.
  Future<UserModel> registerWithEmailAndPassword({
    required String displayName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          )
          .timeout(_requestTimeout);

      final user = credential.user;
      if (user == null) {
        throw const AuthException(
          'Unable to create user account.',
          code: 'null-user',
        );
      }

      final cleanName = displayName.trim();
      await user.updateDisplayName(cleanName).timeout(_requestTimeout);

      final userModel = UserModel(
        uid: user.uid,
        displayName: cleanName,
        email: email.trim(),
        bio: '',
        createdAt: DateTime.now(),
      );

      await _usersRef
          .doc(user.uid)
          .set(userModel.toMap())
          .timeout(_requestTimeout);

      return userModel;
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'AuthService.register FirebaseAuthException: '
        'code=${e.code}, message=${e.message}',
      );
      throw AuthException(
        '${_mapFirebaseAuthError(e)} [${e.code}]',
        code: e.code,
      );
    } on FirebaseException catch (e) {
      debugPrint(
        'AuthService.register FirebaseException: '
        'code=${e.code}, message=${e.message}',
      );
      throw AuthException(
        '[${e.code}] ${e.message ?? 'Failed to save user profile. Please try again.'}',
        code: e.code,
      );
    } on TimeoutException catch (e) {
      debugPrint('AuthService.register TimeoutException: $e');
      throw const AuthException(
        '[timeout] Registration timed out after 15 seconds. '
        'Please check your network and Firebase configuration.',
        code: 'timeout',
      );
    } catch (e, stackTrace) {
      debugPrint('AuthService.register unexpected error: $e\n$stackTrace');
      throw AuthException('Registration failed: $e');
    }
  }

  /// Signs in an existing user using email and password.
  Future<UserModel?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth
          .signInWithEmailAndPassword(
            email: email.trim(),
            password: password,
          )
          .timeout(_requestTimeout);

      final user = credential.user;
      if (user == null) {
        throw const AuthException(
          'Sign-in failed. Please try again.',
          code: 'null-user',
        );
      }

      final existing = await getUserProfile(user.uid);
      if (existing != null) {
        return existing;
      }

      // Ensure a profile document exists even if the account was created outside the app.
      final fallback = UserModel(
        uid: user.uid,
        displayName: user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : (user.email?.split('@').first ?? 'Chat User'),
        email: user.email ?? email.trim(),
        bio: '',
        createdAt: DateTime.now(),
      );
      await _usersRef
          .doc(user.uid)
          .set(fallback.toMap())
          .timeout(_requestTimeout);

      return fallback;
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'AuthService.signIn FirebaseAuthException: '
        'code=${e.code}, message=${e.message}',
      );
      throw AuthException(
        '${_mapFirebaseAuthError(e)} [${e.code}]',
        code: e.code,
      );
    } on FirebaseException catch (e) {
      debugPrint(
        'AuthService.signIn FirebaseException: '
        'code=${e.code}, message=${e.message}',
      );
      throw AuthException(
        '[${e.code}] ${e.message ?? 'Unable to load profile data. Please try again.'}',
        code: e.code,
      );
    } on TimeoutException catch (e) {
      debugPrint('AuthService.signIn TimeoutException: $e');
      throw const AuthException(
        '[timeout] Sign-in timed out after 15 seconds. '
        'Please check your network and Firebase configuration.',
        code: 'timeout',
      );
    } catch (e, stackTrace) {
      debugPrint('AuthService.signIn unexpected error: $e\n$stackTrace');
      throw AuthException('Sign-in failed: $e');
    }
  }

  /// Signs out the current user.
  Future<void> signOut() async {
    await _auth.signOut().timeout(_requestTimeout);
  }

  /// Fetches a single user profile from `users/{uid}`.
  Future<UserModel?> getUserProfile(String uid) async {
    try {
      final doc = await _usersRef.doc(uid).get().timeout(_requestTimeout);
      final data = doc.data();
      if (!doc.exists || data == null) {
        return null;
      }
      return UserModel.fromMap(data, doc.id);
    } on FirebaseException catch (e) {
      debugPrint(
        'AuthService.getUserProfile FirebaseException: '
        'code=${e.code}, message=${e.message}',
      );
      rethrow;
    } on TimeoutException catch (e) {
      debugPrint('AuthService.getUserProfile TimeoutException: $e');
      rethrow;
    }
  }

  /// Streams live profile updates from `users/{uid}`.
  Stream<UserModel?> userProfileStream(String uid) {
    return _usersRef.doc(uid).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) {
        return null;
      }
      return UserModel.fromMap(data, doc.id);
    });
  }

  /// Updates the user's `displayName` and `bio` in Firebase Auth and Firestore.
  Future<UserModel> updateProfile({
    required String uid,
    required String displayName,
    required String bio,
  }) async {
    final cleanName = displayName.trim();
    final cleanBio = bio.trim();

    try {
      final current = _auth.currentUser;
      if (current != null && current.uid == uid) {
        await current.updateDisplayName(cleanName).timeout(_requestTimeout);
      }

      await _usersRef
          .doc(uid)
          .set(
            {
              'displayName': cleanName,
              'bio': cleanBio,
            },
            SetOptions(merge: true),
          )
          .timeout(_requestTimeout);

      final updated = await getUserProfile(uid);
      if (updated != null) {
        return updated;
      }

      return UserModel(
        uid: uid,
        displayName: cleanName,
        email: current?.email ?? '',
        bio: cleanBio,
        createdAt: DateTime.now(),
      );
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'AuthService.updateProfile FirebaseAuthException: '
        'code=${e.code}, message=${e.message}',
      );
      throw AuthException(
        '${_mapFirebaseAuthError(e)} [${e.code}]',
        code: e.code,
      );
    } on FirebaseException catch (e) {
      debugPrint(
        'AuthService.updateProfile FirebaseException: '
        'code=${e.code}, message=${e.message}',
      );
      throw AuthException(
        '[${e.code}] ${e.message ?? 'Could not update profile. Please try again.'}',
        code: e.code,
      );
    } on TimeoutException catch (e) {
      debugPrint('AuthService.updateProfile TimeoutException: $e');
      throw const AuthException(
        '[timeout] Profile update timed out after 15 seconds.',
        code: 'timeout',
      );
    } catch (e, stackTrace) {
      debugPrint('AuthService.updateProfile unexpected error: $e\n$stackTrace');
      throw AuthException('Could not update profile: $e');
    }
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support for help.';
      case 'user-not-found':
        return 'No account found with that email address.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password. Please check and try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled in Firebase Console.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection and try again.';
      default:
        return e.message ?? 'Authentication failed.';
    }
  }
}
