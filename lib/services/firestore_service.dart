import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/default_categories.dart';
import '../models/expense_category.dart';
import '../models/income_record.dart';
import '../models/transaction_record.dart';
import '../models/user_profile.dart';

/// Handles all Cloud Firestore reads and writes scoped to `users/{userId}`.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _userDoc(String userId) {
    return _firestore.collection(AppConstants.usersCollection).doc(userId);
  }

  CollectionReference<Map<String, dynamic>> _categoriesCol(String userId) {
    return _userDoc(userId).collection(AppConstants.categoriesCollection);
  }

  CollectionReference<Map<String, dynamic>> _transactionsCol(String userId) {
    return _userDoc(userId).collection(AppConstants.transactionsCollection);
  }

  CollectionReference<Map<String, dynamic>> _incomeCol(String userId) {
    return _userDoc(userId).collection(AppConstants.incomeCollection);
  }

  // ---------------------------------------------------------------------------
  // User Profile
  // ---------------------------------------------------------------------------

  Future<void> createUserProfile(UserProfile profile) async {
    final docRef = _userDoc(profile.id);
    final existing = await docRef.get();
    if (!existing.exists) {
      await docRef.set(profile.toMap());
    }
    await seedDefaultCategoriesIfNeeded(profile.id);
  }

  Stream<UserProfile?> watchUserProfile(String userId) {
    return _userDoc(userId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return UserProfile.fromMap(snapshot.id, data);
    });
  }

  Future<UserProfile?> getUserProfile(String userId) async {
    final snapshot = await _userDoc(userId).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return UserProfile.fromMap(snapshot.id, data);
  }

  Future<void> updateUserProfile({
    required String userId,
    String? fullName,
    String? profileImageUrl,
    double? openingBalance,
  }) async {
    final updates = <String, dynamic>{};
    if (fullName != null) updates['fullName'] = fullName.trim();
    if (profileImageUrl != null) updates['profileImageUrl'] = profileImageUrl;
    if (openingBalance != null) updates['openingBalance'] = openingBalance;
    if (updates.isEmpty) return;

    await _userDoc(userId).update(updates);
  }

  // ---------------------------------------------------------------------------
  // Categories
  // ---------------------------------------------------------------------------

  /// Seeds the 8 default categories idempotently using fixed document IDs.
  Future<void> seedDefaultCategoriesIfNeeded(String userId) async {
    final existing = await _categoriesCol(userId).limit(1).get();
    if (existing.docs.isNotEmpty) return;

    final batch = _firestore.batch();
    final now = DateTime.now();
    for (final seed in kDefaultCategories) {
      final ref = _categoriesCol(userId).doc(seed.id);
      batch.set(
        ref,
        ExpenseCategory(
          id: seed.id,
          name: seed.name,
          icon: seed.icon,
          isDefault: true,
          isArchived: false,
          createdAt: now,
        ).toMap(),
      );
    }
    await batch.commit();
  }

  Stream<List<ExpenseCategory>> watchCategories(String userId) {
    return _categoriesCol(userId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ExpenseCategory.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> addCategory(String userId, ExpenseCategory category) async {
    await _categoriesCol(userId).doc(category.id).set(category.toMap());
  }

  Future<void> updateCategory(String userId, ExpenseCategory category) async {
    await _categoriesCol(userId).doc(category.id).update({
      'name': category.name.trim(),
      'icon': category.icon,
      'isArchived': category.isArchived,
    });
  }

  Future<void> setCategoryArchived({
    required String userId,
    required String categoryId,
    required bool isArchived,
  }) async {
    await _categoriesCol(userId)
        .doc(categoryId)
        .update({'isArchived': isArchived});
  }

  /// Returns true if at least one transaction references [categoryId].
  Future<bool> hasTransactionsForCategory({
    required String userId,
    required String categoryId,
  }) async {
    final query = await _transactionsCol(userId)
        .where('categoryId', isEqualTo: categoryId)
        .limit(1)
        .get();
    return query.docs.isNotEmpty;
  }

  /// Deletes a category only when no transactions depend on it.
  Future<void> deleteCategoryIfUnused({
    required String userId,
    required String categoryId,
  }) async {
    final inUse = await hasTransactionsForCategory(
      userId: userId,
      categoryId: categoryId,
    );
    if (inUse) {
      throw StateError(
        'This category has existing transactions. Archive it instead.',
      );
    }
    await _categoriesCol(userId).doc(categoryId).delete();
  }

  // ---------------------------------------------------------------------------
  // Transactions (with idempotency)
  // ---------------------------------------------------------------------------

  Stream<List<TransactionRecord>> watchTransactions(String userId) {
    return _transactionsCol(userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => TransactionRecord.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Saves a transaction idempotently using [record.paymentReference] as the
  /// Firestore document ID. If a document already exists for that reference,
  /// it is not overwritten.
  Future<bool> createTransactionIdempotent(
    String userId,
    TransactionRecord record,
  ) async {
    final docRef = _transactionsCol(userId).doc(record.paymentReference);
    return _firestore.runTransaction((txn) async {
      final snapshot = await txn.get(docRef);
      if (snapshot.exists) {
        return false; // Duplicate prevented
      }
      txn.set(docRef, record.toMap());
      return true;
    });
  }

  /// Updates an existing transaction's status and verification metadata.
  Future<void> updateTransactionStatus({
    required String userId,
    required String paymentReference,
    required TransactionStatus status,
    required String verificationSource,
    String? clientCallbackStatus,
  }) async {
    await _transactionsCol(userId).doc(paymentReference).update({
      'status': status.name,
      'verificationSource': verificationSource,
      'clientCallbackStatus': clientCallbackStatus,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  // ---------------------------------------------------------------------------
  // Income
  // ---------------------------------------------------------------------------

  Stream<List<IncomeRecord>> watchIncome(String userId) {
    return _incomeCol(userId)
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => IncomeRecord.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> addIncome(String userId, IncomeRecord record) async {
    await _incomeCol(userId).doc(record.id).set(record.toMap());
  }

  Future<void> deleteIncome(String userId, String incomeId) async {
    await _incomeCol(userId).doc(incomeId).delete();
  }
}
