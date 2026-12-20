import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

enum AuthStatus { initializing, unauthenticated, authenticated }

/// Manages Firebase Authentication state and exposes sign-in/up/out actions.
class AppAuthProvider extends ChangeNotifier {
  AppAuthProvider({
    AuthService? authService,
    FirestoreService? firestoreService,
  })  : _authService = authService ?? AuthService(),
        _firestoreService = firestoreService ?? FirestoreService() {
    _listenToAuthChanges();
  }

  final AuthService _authService;
  final FirestoreService _firestoreService;

  StreamSubscription<User?>? _authSub;

  AuthStatus _status = AuthStatus.initializing;
  AuthStatus get status => _status;

  User? _firebaseUser;
  User? get firebaseUser => _firebaseUser;

  String? get userId => _firebaseUser?.uid;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void _listenToAuthChanges() {
    _authSub = _authService.authStateChanges.listen((user) {
      _firebaseUser = user;
      _status = user == null
          ? AuthStatus.unauthenticated
          : AuthStatus.authenticated;
      notifyListeners();
    });
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final credential = await _authService.signInWithEmail(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        // Ensure Firestore profile & default categories exist even if a prior
        // registration was interrupted.
        await _firestoreService.createUserProfile(
          UserProfile(
            id: user.uid,
            fullName: user.displayName ?? email.split('@').first,
            email: user.email ?? email.trim(),
            createdAt: DateTime.now(),
          ),
        );
      }
      return true;
    } catch (error) {
      _errorMessage = AuthService.friendlyError(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final credential = await _authService.signUpWithEmail(
        fullName: fullName,
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        await _firestoreService.createUserProfile(
          UserProfile(
            id: user.uid,
            fullName: fullName.trim(),
            email: email.trim(),
            openingBalance: 0.0,
            createdAt: DateTime.now(),
          ),
        );
      }
      return true;
    } catch (error) {
      _errorMessage = AuthService.friendlyError(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _errorMessage = null;
    await _authService.signOut();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
