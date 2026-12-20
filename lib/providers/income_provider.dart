import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/income_record.dart';
import '../services/firestore_service.dart';

/// Manages manually entered income records for the authenticated user.
class IncomeProvider extends ChangeNotifier {
  IncomeProvider({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  final FirestoreService _firestoreService;
  final Uuid _uuid = const Uuid();

  StreamSubscription<List<IncomeRecord>>? _sub;
  String? _currentUserId;

  List<IncomeRecord> _incomeList = const [];
  List<IncomeRecord> get incomeList => _incomeList;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  double get totalIncome =>
      _incomeList.fold(0.0, (sum, item) => sum + item.amount);

  void bindToUser(String? userId) {
    if (_currentUserId == userId) return;
    _sub?.cancel();
    _currentUserId = userId;
    _incomeList = const [];
    _errorMessage = null;

    if (userId == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    _sub = _firestoreService.watchIncome(userId).listen(
      (list) {
        _incomeList = list;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = 'Failed to load income: $error';
        notifyListeners();
      },
    );
  }

  Future<bool> addIncome({
    required String title,
    required double amount,
    required DateTime date,
    String? note,
  }) async {
    final userId = _currentUserId;
    if (userId == null) return false;

    try {
      final record = IncomeRecord(
        id: 'inc_${_uuid.v4()}',
        title: title.trim(),
        amount: amount,
        note: note,
        date: date,
        createdAt: DateTime.now(),
      );
      await _firestoreService.addIncome(userId, record);
      _errorMessage = null;
      return true;
    } catch (error) {
      _errorMessage = 'Could not save income: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteIncome(String incomeId) async {
    final userId = _currentUserId;
    if (userId == null) return false;

    try {
      await _firestoreService.deleteIncome(userId, incomeId);
      return true;
    } catch (error) {
      _errorMessage = 'Could not delete income: $error';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
