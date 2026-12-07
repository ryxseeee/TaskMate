import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../core/services/local_storage.dart';
import '../firebase_options.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser =>
      DefaultFirebaseOptions.isConfigured ? _auth.currentUser : null;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Sign In with Email and Password
  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();

    // 1. If real Firebase is configured, attempt Firebase Auth
    if (DefaultFirebaseOptions.isConfigured) {
      try {
        final credential = await _auth.signInWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );

        final user = credential.user;
        if (user == null) {
          throw Exception('Login failed: user profile is empty.');
        }

        final userModel = await getUserProfile(user.uid) ??
            UserModel(
              uid: user.uid,
              email: user.email ?? cleanEmail,
              displayName: user.displayName ?? cleanEmail.split('@').first,
              createdAt: DateTime.now(),
            );

        await LocalStorageService.cacheUser(userModel);
        return userModel;
      } on FirebaseAuthException catch (e) {
        throw _handleAuthException(e);
      } catch (e) {
        throw Exception('Authentication error: ${e.toString()}');
      }
    }

    // 2. Offline / Local Student Mode (runs before Firebase project configuration)
    final storedAccount = await LocalStorageService.getLocalAccount(cleanEmail);
    if (storedAccount != null) {
      final storedPass = storedAccount['password'] as String?;
      if (storedPass != password) {
        throw Exception('Incorrect password. Please verify and try again.');
      }

      final userMap = Map<String, dynamic>.from(storedAccount['user'] as Map);
      final user = UserModel.fromMap(userMap);
      await LocalStorageService.cacheUser(user);
      return user;
    }

    // If no account exists locally yet, let user know to register or allow instant demo login
    throw Exception('No student account found with $cleanEmail. Please tap "Register now" below to create one.');
  }

  /// Register with Email, Password, and Full Name
  Future<UserModel> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final cleanEmail = email.trim();
    final cleanName = displayName.trim();

    // 1. If real Firebase is configured, register with Firebase Auth & Cloud Firestore
    if (DefaultFirebaseOptions.isConfigured) {
      try {
        final credential = await _auth.createUserWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );

        final user = credential.user;
        if (user == null) {
          throw Exception('Registration failed: could not create user.');
        }

        await user.updateDisplayName(cleanName);

        final newUser = UserModel(
          uid: user.uid,
          email: cleanEmail,
          displayName: cleanName,
          notificationEnabled: true,
          createdAt: DateTime.now(),
        );

        await _firestore.collection('users').doc(user.uid).set(newUser.toMap());
        await LocalStorageService.cacheUser(newUser);

        return newUser;
      } on FirebaseAuthException catch (e) {
        throw _handleAuthException(e);
      } catch (e) {
        throw Exception('Registration error: ${e.toString()}');
      }
    }

    // 2. Offline / Local Student Mode: Persistent registration in local database
    final existing = await LocalStorageService.getLocalAccount(cleanEmail);
    if (existing != null) {
      throw Exception('An account with this email address already exists. Please sign in instead.');
    }

    final newUser = UserModel(
      uid: const Uuid().v4(),
      email: cleanEmail,
      displayName: cleanName,
      notificationEnabled: true,
      createdAt: DateTime.now(),
    );

    await LocalStorageService.saveLocalAccount(
      email: cleanEmail,
      password: password,
      user: newUser,
    );

    return newUser;
  }

  /// Password Reset Email
  Future<void> sendPasswordReset(String email) async {
    final cleanEmail = email.trim();

    if (DefaultFirebaseOptions.isConfigured) {
      try {
        await _auth.sendPasswordResetEmail(email: cleanEmail);
      } on FirebaseAuthException catch (e) {
        throw _handleAuthException(e);
      } catch (e) {
        throw Exception('Failed to send reset email: ${e.toString()}');
      }
    } else {
      // Local mode password reset acknowledgment
      final account = await LocalStorageService.getLocalAccount(cleanEmail);
      if (account == null) {
        throw Exception('No student account found with this email.');
      }
    }
  }

  /// Fetch user profile from Firestore or local cache
  Future<UserModel?> getUserProfile(String uid) async {
    if (DefaultFirebaseOptions.isConfigured) {
      try {
        final doc = await _firestore.collection('users').doc(uid).get();
        if (doc.exists && doc.data() != null) {
          final model = UserModel.fromMap(doc.data()!, doc.id);
          await LocalStorageService.cacheUser(model);
          return model;
        }
      } catch (e) {
        debugPrint('Error getting profile from Firestore: $e');
      }
    }

    return await LocalStorageService.getCachedUser();
  }

  /// Update user profile
  Future<void> updateUserProfile(UserModel user) async {
    if (DefaultFirebaseOptions.isConfigured) {
      try {
        await _firestore.collection('users').doc(user.uid).set(
              user.toMap(),
              SetOptions(merge: true),
            );

        if (currentUser != null && currentUser!.displayName != user.displayName) {
          await currentUser!.updateDisplayName(user.displayName);
        }
      } catch (e) {
        debugPrint('Error updating profile in Firestore: $e');
      }
    }

    // Update in local accounts database as well
    final account = await LocalStorageService.getLocalAccount(user.email);
    if (account != null) {
      await LocalStorageService.saveLocalAccount(
        email: user.email,
        password: account['password'] as String? ?? '',
        user: user,
      );
    } else {
      await LocalStorageService.cacheUser(user);
    }
  }

  /// Sign Out
  Future<void> signOut() async {
    try {
      if (DefaultFirebaseOptions.isConfigured) {
        await _auth.signOut();
      }
      await LocalStorageService.clearCache();
    } catch (e) {
      debugPrint('Sign out notice: $e');
    }
  }

  /// Human-friendly Firebase Auth error mappings
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No student account found with this email address.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect password or email. Please check and try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email address.';
      case 'invalid-email':
        return 'The email address format is invalid.';
      case 'weak-password':
        return 'Password must be at least 6 characters with good strength.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment before trying again.';
      case 'network-request-failed':
        return 'Network connection failed. Please verify your internet connection.';
      case 'api-key-not-valid':
        return 'Firebase API key is not configured. Run "flutterfire configure" or connect in Local Student Mode.';
      default:
        return e.message ?? 'An unexpected authentication error occurred.';
    }
  }
}
