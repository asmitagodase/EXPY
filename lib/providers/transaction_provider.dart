import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/transaction_record.dart';
import '../models/upi_app_info.dart';
import '../services/firestore_service.dart';
import '../services/payment_service.dart';
import '../services/payment_verification_service.dart';

/// Holds the result of initiating and safely recording a UPI payment.
class PaymentFlowOutcome {
  const PaymentFlowOutcome({
    required this.record,
    required this.verification,
    required this.wasDuplicate,
  });

  final TransactionRecord record;
  final PaymentVerificationResult verification;
  final bool wasDuplicate;
}

/// Manages transaction history and the UPI payment initiation/recording flow.
class TransactionProvider extends ChangeNotifier {
  TransactionProvider({
    FirestoreService? firestoreService,
    PaymentService? paymentService,
    PaymentVerificationService? verificationService,
  })  : _firestoreService = firestoreService ?? FirestoreService(),
        _paymentService = paymentService ?? PaymentService(),
        _verificationService =
            verificationService ?? const UnconfiguredPaymentVerificationService();

  final FirestoreService _firestoreService;
  final PaymentService _paymentService;
  final PaymentVerificationService _verificationService;
  final Uuid _uuid = const Uuid();

  StreamSubscription<List<TransactionRecord>>? _sub;
  String? _currentUserId;

  List<TransactionRecord> _transactions = const [];
  List<TransactionRecord> get transactions => _transactions;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isProcessingPayment = false;
  bool get isProcessingPayment => _isProcessingPayment;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool get isVerificationConfigured => _verificationService.isConfigured;

  /// Only authoritatively successful expense transactions count as expenses.
  double get totalExpenses => _transactions
      .where((t) => t.countsAsExpense)
      .fold(0.0, (sum, t) => sum + t.amount);

  /// Totals by category ID across successful expenses only.
  Map<String, double> get expensesByCategory {
    final map = <String, double>{};
    for (final txn in _transactions) {
      if (!txn.countsAsExpense) continue;
      map[txn.categoryId] = (map[txn.categoryId] ?? 0.0) + txn.amount;
    }
    return map;
  }

  int get pendingCount => _transactions
      .where((t) => t.status == TransactionStatus.pending)
      .length;

  void bindToUser(String? userId) {
    if (_currentUserId == userId) return;
    _sub?.cancel();
    _currentUserId = userId;
    _transactions = const [];
    _errorMessage = null;

    if (userId == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    _sub = _firestoreService.watchTransactions(userId).listen(
      (list) {
        _transactions = list;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = 'Failed to load transactions: $error';
        notifyListeners();
      },
    );
  }

  Future<List<UpiAppInfo>> getInstalledUpiApps() {
    return _paymentService.getInstalledUpiApps();
  }

  /// Generates a unique idempotency reference for a new payment attempt.
  String generatePaymentReference() {
    return 'EXPY-${_uuid.v4().replaceAll('-', '').substring(0, 16).toUpperCase()}';
  }

  /// Executes the secure payment initiation workflow:
  /// 1. Persists a `pending` record idempotently BEFORE handing off to the
  ///    external UPI app so the intent cannot be silently lost or duplicated.
  /// 2. Launches the chosen UPI app via Android intent / deep link.
  /// 3. Passes the unverified callback payload to [PaymentVerificationService].
  /// 4. Updates the record with the verifier's outcome (keeping it `pending`
  ///    when no trusted backend/PSP verifier is configured).
  Future<PaymentFlowOutcome?> initiateAndRecordPayment({
    required UpiAppInfo app,
    required String upiId,
    required String merchantName,
    required double amount,
    required String categoryId,
    String? note,
    String? existingReference,
  }) async {
    final userId = _currentUserId;
    if (userId == null) {
      _errorMessage = 'Please sign in before making a payment.';
      notifyListeners();
      return null;
    }

    _isProcessingPayment = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final reference = existingReference ?? generatePaymentReference();
      final now = DateTime.now();

      final initialRecord = TransactionRecord(
        id: reference,
        type: TransactionType.expense,
        amount: amount,
        categoryId: categoryId,
        merchantName: merchantName,
        upiId: upiId,
        note: note,
        status: TransactionStatus.pending,
        paymentReference: reference,
        upiAppName: app.appName,
        verificationSource: 'initiated',
        createdAt: now,
        updatedAt: now,
      );

      final created = await _firestoreService.createTransactionIdempotent(
        userId,
        initialRecord,
      );

      if (!created) {
        final existing = _transactions.firstWhere(
          (t) => t.paymentReference == reference,
          orElse: () => initialRecord,
        );
        return PaymentFlowOutcome(
          record: existing,
          verification: const PaymentVerificationResult(
            status: TransactionStatus.pending,
            verificationSource: 'duplicate_prevented',
            isAuthoritative: false,
            explanation:
                'A transaction with this payment reference already exists. Duplicate prevented.',
          ),
          wasDuplicate: true,
        );
      }

      final intentResult = await _paymentService.initiatePayment(
        app: app,
        upiId: upiId,
        payeeName: merchantName,
        amount: amount,
        paymentReference: reference,
        note: note,
      );

      final verification = await _verificationService.verifyPayment(
        paymentReference: reference,
        amount: amount,
        upiId: upiId,
        intentResult: intentResult,
      );

      await _firestoreService.updateTransactionStatus(
        userId: userId,
        paymentReference: reference,
        status: verification.status,
        verificationSource: verification.verificationSource,
        clientCallbackStatus: intentResult.clientStatus,
      );

      final finalRecord = initialRecord.copyWith(
        status: verification.status,
        verificationSource: verification.verificationSource,
        clientCallbackStatus: intentResult.clientStatus,
        updatedAt: DateTime.now(),
      );

      return PaymentFlowOutcome(
        record: finalRecord,
        verification: verification,
        wasDuplicate: false,
      );
    } catch (error) {
      _errorMessage = 'Payment could not be completed: $error';
      return null;
    } finally {
      _isProcessingPayment = false;
      notifyListeners();
    }
  }

  /// Re-runs the configured [PaymentVerificationService] for a pending
  /// transaction. Without a configured PSP/backend, it safely stays Pending.
  Future<PaymentVerificationResult?> recheckVerification(
    TransactionRecord record,
  ) async {
    final userId = _currentUserId;
    if (userId == null) return null;

    final result = await _verificationService.verifyPayment(
      paymentReference: record.paymentReference,
      amount: record.amount,
      upiId: record.upiId,
      intentResult: UpiIntentResult(
        launched: true,
        clientStatus: record.clientCallbackStatus,
        txnRef: record.paymentReference,
      ),
    );

    if (result.status != record.status ||
        result.verificationSource != record.verificationSource) {
      await _firestoreService.updateTransactionStatus(
        userId: userId,
        paymentReference: record.paymentReference,
        status: result.status,
        verificationSource: result.verificationSource,
        clientCallbackStatus: record.clientCallbackStatus,
      );
    }
    return result;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
