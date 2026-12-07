import 'dart:async';
import 'package:flutter/material.dart';
import '../core/services/local_storage.dart';
import '../firebase_options.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

enum AuthStatus { uninitialized, authenticated, unauthenticated, loading }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  StreamSubscription? _authSub;

  AuthStatus _status = AuthStatus.uninitialized;
  UserModel? _user;
  String? _errorMessage;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated && _user != null;

  AuthProvider() {
    _init();
  }

  void _init() {
    if (DefaultFirebaseOptions.isConfigured) {
      _authSub = _authService.authStateChanges.listen((firebaseUser) async {
        if (firebaseUser != null) {
          _user = await _authService.getUserProfile(firebaseUser.uid);
          _status = AuthStatus.authenticated;
        } else {
          _user = null;
          _status = AuthStatus.unauthenticated;
        }
        notifyListeners();
      });
    } else {
      // Local student mode: check cached session
      LocalStorageService.getCachedUser().then((cached) {
        if (cached != null) {
          _user = cached;
          _status = AuthStatus.authenticated;
        } else {
          _user = null;
          _status = AuthStatus.unauthenticated;
        }
        notifyListeners();
      });
    }
  }

  Future<bool> demoSignIn() async {
    _setLoading(true);
    _errorMessage = null;

    try {
      try {
        _user = await _authService.register(
          email: 'alex.johnson@university.edu',
          password: 'password123',
          displayName: 'Alex Johnson',
        );
      } catch (_) {
        _user = await _authService.signIn(
          email: 'alex.johnson@university.edu',
          password: 'password123',
        );
      }
      _status = AuthStatus.authenticated;
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _status = AuthStatus.unauthenticated;
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signIn(String email, String password) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      _user = await _authService.signIn(email: email, password: password);
      _status = AuthStatus.authenticated;
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _status = AuthStatus.unauthenticated;
      _setLoading(false);
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      _user = await _authService.register(
        email: email,
        password: password,
        displayName: displayName,
      );
      _status = AuthStatus.authenticated;
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _status = AuthStatus.unauthenticated;
      _setLoading(false);
      return false;
    }
  }

  Future<bool> resetPassword(String email) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await _authService.sendPasswordReset(email);
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _setLoading(false);
      return false;
    }
  }

  Future<bool> updateProfile(UserModel updatedUser) async {
    _setLoading(true);
    try {
      await _authService.updateUserProfile(updatedUser);
      _user = updatedUser;
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _setLoading(false);
      return false;
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _authService.signOut();
      _user = null;
      _status = AuthStatus.unauthenticated;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    if (loading) {
      _status = AuthStatus.loading;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
