import 'package:expy/models/transaction_record.dart';
import 'package:expy/providers/dashboard_provider.dart';
import 'package:expy/services/payment_verification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DashboardSummary', () {
    test('computes closing balance as opening + income - expenses', () {
      const summary = DashboardSummary(
        openingBalance: 1000,
        totalIncome: 5000,
        totalExpenses: 1750.5,
      );

      expect(summary.closingBalance, 4249.5);
    });
  });

  group('TransactionRecord.countsAsExpense', () {
    TransactionRecord makeRecord(TransactionStatus status) {
      final now = DateTime(2026, 12, 19);
      return TransactionRecord(
        id: 'EXPY-TEST1',
        type: TransactionType.expense,
        amount: 200,
        categoryId: 'default_food',
        merchantName: 'Test Merchant',
        upiId: 'test@upi',
        status: status,
        paymentReference: 'EXPY-TEST1',
        createdAt: now,
        updatedAt: now,
      );
    }

    test('counts only successful expense transactions', () {
      expect(makeRecord(TransactionStatus.successful).countsAsExpense, isTrue);
      expect(makeRecord(TransactionStatus.pending).countsAsExpense, isFalse);
      expect(makeRecord(TransactionStatus.failed).countsAsExpense, isFalse);
    });
  });

  group('UnconfiguredPaymentVerificationService', () {
    const verifier = UnconfiguredPaymentVerificationService();

    test('never promotes unverified client SUCCESS callback to successful',
        () async {
      final result = await verifier.verifyPayment(
        paymentReference: 'EXPY-ABC',
        amount: 100,
        upiId: 'shop@upi',
        intentResult: const UpiIntentResult(
          launched: true,
          clientStatus: 'SUCCESS',
        ),
      );

      expect(result.status, TransactionStatus.pending);
      expect(result.isAuthoritative, isFalse);
      expect(result.verificationSource, 'unverified_client_intent');
    });

    test('marks transaction failed when intent fails to launch', () async {
      final result = await verifier.verifyPayment(
        paymentReference: 'EXPY-DEF',
        amount: 100,
        upiId: 'shop@upi',
        intentResult: const UpiIntentResult(
          launched: false,
          errorMessage: 'Selected app is not installed.',
        ),
      );

      expect(result.status, TransactionStatus.failed);
      expect(result.isAuthoritative, isTrue);
    });
  });
}
