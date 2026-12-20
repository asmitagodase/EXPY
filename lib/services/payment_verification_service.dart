import '../models/transaction_record.dart';

/// Raw unverified payload returned by an external UPI app intent callback.
class UpiIntentResult {
  const UpiIntentResult({
    required this.launched,
    this.rawResponse,
    this.clientStatus,
    this.responseCode,
    this.approvalRefNo,
    this.txnRef,
    this.errorMessage,
  });

  final bool launched;
  final String? rawResponse;
  final String? clientStatus;
  final String? responseCode;
  final String? approvalRefNo;
  final String? txnRef;
  final String? errorMessage;

  factory UpiIntentResult.fromChannelMap(Map<dynamic, dynamic> map) {
    return UpiIntentResult(
      launched: (map['launched'] as bool?) ?? false,
      rawResponse: map['rawResponse'] as String?,
      clientStatus: map['status'] as String?,
      responseCode: map['responseCode'] as String?,
      approvalRefNo: map['approvalRefNo'] as String?,
      txnRef: map['txnRef'] as String?,
      errorMessage: map['errorMessage'] as String?,
    );
  }
}

/// Authoritative outcome produced by a [PaymentVerificationService].
class PaymentVerificationResult {
  const PaymentVerificationResult({
    required this.status,
    required this.verificationSource,
    required this.isAuthoritative,
    required this.explanation,
  });

  final TransactionStatus status;
  final String verificationSource;
  final bool isAuthoritative;
  final String explanation;
}

/// Contract for verifying a UPI payment with a trusted backend, PSP, or
/// acquirer webhook/API.
///
/// Client-side UPI intent callbacks are NOT authoritative proof of payment.
/// Replace [UnconfiguredPaymentVerificationService] with an implementation
/// that queries your trusted server / PSP order-status endpoint once
/// credentials and merchant onboarding are available.
abstract class PaymentVerificationService {
  bool get isConfigured;

  Future<PaymentVerificationResult> verifyPayment({
    required String paymentReference,
    required double amount,
    required String upiId,
    required UpiIntentResult intentResult,
  });
}

/// Default MVP verifier used when no authorized PSP / acquirer backend is
/// connected yet.
///
/// Security guarantee: NEVER marks a transaction as [TransactionStatus.successful]
/// based solely on an unverified client-side UPI intent callback.
class UnconfiguredPaymentVerificationService
    implements PaymentVerificationService {
  const UnconfiguredPaymentVerificationService();

  @override
  bool get isConfigured => false;

  @override
  Future<PaymentVerificationResult> verifyPayment({
    required String paymentReference,
    required double amount,
    required String upiId,
    required UpiIntentResult intentResult,
  }) async {
    if (!intentResult.launched) {
      return PaymentVerificationResult(
        status: TransactionStatus.failed,
        verificationSource: 'intent_launch_failed',
        isAuthoritative: true,
        explanation: intentResult.errorMessage ??
            'Could not launch the selected UPI app.',
      );
    }

    final normalizedClientStatus =
        (intentResult.clientStatus ?? '').trim().toLowerCase();

    if (normalizedClientStatus == 'submitted' ||
        normalizedClientStatus == 'pending' ||
        normalizedClientStatus.isEmpty) {
      return const PaymentVerificationResult(
        status: TransactionStatus.pending,
        verificationSource: 'unverified_client_intent',
        isAuthoritative: false,
        explanation:
            'Payment was handed off to your UPI app and saved as Pending. '
            'Connect an authorized PSP/backend verifier to confirm final settlement automatically.',
      );
    }

    // Even if the client app returns "SUCCESS" or "FAILURE", do not treat an
    // unsigned client-side callback as authoritative proof of settlement.
    return PaymentVerificationResult(
      status: TransactionStatus.pending,
      verificationSource: 'unverified_client_intent',
      isAuthoritative: false,
      explanation:
          'Your UPI app returned an unverified status ("${intentResult.clientStatus}"). '
          'For security, EXPY keeps this transaction Pending until verified by an authorized payment provider.',
    );
  }
}
