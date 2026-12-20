import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType {
  expense,
  income;

  static TransactionType fromString(String? value) {
    return value == 'income' ? TransactionType.income : TransactionType.expense;
  }
}

enum TransactionStatus {
  pending,
  successful,
  failed;

  String get label {
    switch (this) {
      case TransactionStatus.pending:
        return 'Pending';
      case TransactionStatus.successful:
        return 'Successful';
      case TransactionStatus.failed:
        return 'Failed';
    }
  }

  static TransactionStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'successful':
      case 'success':
        return TransactionStatus.successful;
      case 'failed':
      case 'failure':
        return TransactionStatus.failed;
      default:
        return TransactionStatus.pending;
    }
  }
}

/// Represents a UPI payment transaction stored at
/// `users/{userId}/transactions/{transactionId}`.
///
/// The document ID matches [paymentReference] to guarantee idempotency and
/// prevent duplicate records.
class TransactionRecord {
  const TransactionRecord({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.merchantName,
    required this.upiId,
    this.note,
    required this.status,
    required this.paymentReference,
    this.upiAppName,
    this.verificationSource,
    this.clientCallbackStatus,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final TransactionType type;
  final double amount;
  final String categoryId;
  final String merchantName;
  final String upiId;
  final String? note;
  final TransactionStatus status;
  final String paymentReference;
  final String? upiAppName;

  /// Identifies whether status came from a trusted backend/PSP verifier or
  /// remains unverified from a client-side UPI intent callback.
  final String? verificationSource;

  /// Raw unverified status reported by the external UPI app callback, if any.
  /// Stored strictly for audit/troubleshooting; never used alone to mark paid.
  final String? clientCallbackStatus;

  final DateTime createdAt;
  final DateTime updatedAt;

  bool get countsAsExpense =>
      type == TransactionType.expense && status == TransactionStatus.successful;

  TransactionRecord copyWith({
    TransactionStatus? status,
    String? verificationSource,
    String? clientCallbackStatus,
    String? upiAppName,
    DateTime? updatedAt,
  }) {
    return TransactionRecord(
      id: id,
      type: type,
      amount: amount,
      categoryId: categoryId,
      merchantName: merchantName,
      upiId: upiId,
      note: note,
      status: status ?? this.status,
      paymentReference: paymentReference,
      upiAppName: upiAppName ?? this.upiAppName,
      verificationSource: verificationSource ?? this.verificationSource,
      clientCallbackStatus: clientCallbackStatus ?? this.clientCallbackStatus,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.name,
      'amount': amount,
      'categoryId': categoryId,
      'merchantName': merchantName.trim(),
      'upiId': upiId.trim(),
      'note': (note != null && note!.trim().isNotEmpty) ? note!.trim() : null,
      'status': status.name,
      'paymentReference': paymentReference,
      'upiAppName': upiAppName,
      'verificationSource': verificationSource,
      'clientCallbackStatus': clientCallbackStatus,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory TransactionRecord.fromMap(String id, Map<String, dynamic> map) {
    final amountRaw = map['amount'];
    final createdAtRaw = map['createdAt'];
    final updatedAtRaw = map['updatedAt'];
    return TransactionRecord(
      id: id,
      type: TransactionType.fromString(map['type'] as String?),
      amount: amountRaw is num ? amountRaw.toDouble() : 0.0,
      categoryId: (map['categoryId'] as String?) ?? 'default_other',
      merchantName: (map['merchantName'] as String?) ?? 'Unknown Merchant',
      upiId: (map['upiId'] as String?) ?? '',
      note: map['note'] as String?,
      status: TransactionStatus.fromString(map['status'] as String?),
      paymentReference: (map['paymentReference'] as String?) ?? id,
      upiAppName: map['upiAppName'] as String?,
      verificationSource: map['verificationSource'] as String?,
      clientCallbackStatus: map['clientCallbackStatus'] as String?,
      createdAt: createdAtRaw is Timestamp
          ? createdAtRaw.toDate()
          : DateTime.now(),
      updatedAt: updatedAtRaw is Timestamp
          ? updatedAtRaw.toDate()
          : DateTime.now(),
    );
  }
}
