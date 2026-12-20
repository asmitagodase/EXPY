import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';

/// Manages the authenticated user's profile document and opening balance.
class UserProvider extends ChangeNotifier {
  UserProvider({
    FirestoreService? firestoreService,
    StorageService? storageService,
    AuthService? authService,
  })  : _firestoreService = firestoreService ?? FirestoreService(),
        _storageService = storageService ?? StorageService(),
        _authService = authService ?? AuthService();

  final FirestoreService _firestoreService;
  final StorageService _storageService;
  final AuthService _authService;

  StreamSubscription<UserProfile?>? _profileSub;
  String? _currentUserId;

  UserProfile? _profile;
  UserProfile? get profile => _profile;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  double get openingBalance => _profile?.openingBalance ?? 0.0;

  void bindToUser(String? userId) {
    if (_currentUserId == userId) return;
    _profileSub?.cancel();
    _currentUserId = userId;
    _profile = null;
    _errorMessage = null;

    if (userId == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    _profileSub = _firestoreService.watchUserProfile(userId).listen(
      (profile) {
        _profile = profile;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = 'Unable to load profile: $error';
        notifyListeners();
      },
    );
  }

  Future<bool> updateProfile({
    required String fullName,
    double? openingBalance,
    File? newImageFile,
  }) async {
    final userId = _currentUserId;
    if (userId == null) return false;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      String? photoUrl;
      if (newImageFile != null) {
        photoUrl = await _storageService.uploadProfileImage(
          userId: userId,
          imageFile: newImageFile,
        );
        await _authService.updatePhotoUrl(photoUrl);
      }

      await _firestoreService.updateUserProfile(
        userId: userId,
        fullName: fullName,
        profileImageUrl: photoUrl,
        openingBalance: openingBalance,
      );
      await _authService.updateDisplayName(fullName);
      return true;
    } catch (error) {
      _errorMessage = 'Failed to update profile: $error';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateOpeningBalance(double openingBalance) async {
    final userId = _currentUserId;
    if (userId == null) return false;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _firestoreService.updateUserProfile(
        userId: userId,
        openingBalance: openingBalance,
      );
      return true;
    } catch (error) {
      _errorMessage = 'Failed to update opening balance: $error';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    super.dispose();
  }
}
