import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/expense_category.dart';
import '../services/firestore_service.dart';

/// Manages expense categories for the authenticated user.
class CategoryProvider extends ChangeNotifier {
  CategoryProvider({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  final FirestoreService _firestoreService;
  final Uuid _uuid = const Uuid();

  StreamSubscription<List<ExpenseCategory>>? _sub;
  String? _currentUserId;

  List<ExpenseCategory> _categories = const [];
  List<ExpenseCategory> get categories => _categories;

  List<ExpenseCategory> get activeCategories =>
      _categories.where((c) => !c.isArchived).toList();

  List<ExpenseCategory> get archivedCategories =>
      _categories.where((c) => c.isArchived).toList();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  ExpenseCategory? findById(String categoryId) {
    for (final category in _categories) {
      if (category.id == categoryId) return category;
    }
    return null;
  }

  String nameForId(String categoryId) {
    return findById(categoryId)?.name ?? 'Other';
  }

  void bindToUser(String? userId) {
    if (_currentUserId == userId) return;
    _sub?.cancel();
    _currentUserId = userId;
    _categories = const [];
    _errorMessage = null;

    if (userId == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    // Ensure defaults exist for returning users.
    _firestoreService.seedDefaultCategoriesIfNeeded(userId);

    _sub = _firestoreService.watchCategories(userId).listen(
      (list) {
        _categories = list;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = 'Failed to load categories: $error';
        notifyListeners();
      },
    );
  }

  Future<ExpenseCategory?> addCategory({
    required String name,
    required String icon,
  }) async {
    final userId = _currentUserId;
    if (userId == null) return null;

    final normalized = name.trim().toLowerCase();
    final duplicate = _categories.any(
      (c) => !c.isArchived && c.name.trim().toLowerCase() == normalized,
    );
    if (duplicate) {
      _errorMessage = 'A category named "$name" already exists.';
      notifyListeners();
      return null;
    }

    try {
      final category = ExpenseCategory(
        id: 'cat_${_uuid.v4()}',
        name: name.trim(),
        icon: icon,
        isDefault: false,
        isArchived: false,
        createdAt: DateTime.now(),
      );
      await _firestoreService.addCategory(userId, category);
      _errorMessage = null;
      return category;
    } catch (error) {
      _errorMessage = 'Could not add category: $error';
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateCategory(ExpenseCategory category) async {
    final userId = _currentUserId;
    if (userId == null) return false;

    try {
      await _firestoreService.updateCategory(userId, category);
      _errorMessage = null;
      return true;
    } catch (error) {
      _errorMessage = 'Could not update category: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> setArchived(String categoryId, bool isArchived) async {
    final userId = _currentUserId;
    if (userId == null) return false;

    try {
      await _firestoreService.setCategoryArchived(
        userId: userId,
        categoryId: categoryId,
        isArchived: isArchived,
      );
      return true;
    } catch (error) {
      _errorMessage = 'Could not update category status: $error';
      notifyListeners();
      return false;
    }
  }

  /// Checks whether the category is used by any transaction; if so, refuses
  /// deletion and advises archiving instead.
  Future<({bool success, String message})> deleteOrExplain(
    ExpenseCategory category,
  ) async {
    final userId = _currentUserId;
    if (userId == null) {
      return (success: false, message: 'Please sign in first.');
    }

    try {
      final inUse = await _firestoreService.hasTransactionsForCategory(
        userId: userId,
        categoryId: category.id,
      );
      if (inUse) {
        return (
          success: false,
          message:
              '"${category.name}" is used by existing transactions. Archive it instead to preserve history.',
        );
      }

      await _firestoreService.deleteCategoryIfUnused(
        userId: userId,
        categoryId: category.id,
      );
      return (success: true, message: '"${category.name}" deleted.');
    } catch (error) {
      return (success: false, message: 'Could not delete category: $error');
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
