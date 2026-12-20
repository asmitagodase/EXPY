import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a manually entered income record stored at
/// `users/{userId}/income/{incomeId}`.
class IncomeRecord {
  const IncomeRecord({
    required this.id,
    required this.title,
    required this.amount,
    this.note,
    required this.date,
    required this.createdAt,
  });

  final String id;
  final String title;
  final double amount;
  final String? note;
  final DateTime date;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'title': title.trim(),
      'amount': amount,
      'note': (note != null && note!.trim().isNotEmpty) ? note!.trim() : null,
      'date': Timestamp.fromDate(date),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory IncomeRecord.fromMap(String id, Map<String, dynamic> map) {
    final amountRaw = map['amount'];
    final dateRaw = map['date'];
    final createdAtRaw = map['createdAt'];
    return IncomeRecord(
      id: id,
      title: (map['title'] as String?) ?? 'Income',
      amount: amountRaw is num ? amountRaw.toDouble() : 0.0,
      note: map['note'] as String?,
      date: dateRaw is Timestamp ? dateRaw.toDate() : DateTime.now(),
      createdAt: createdAtRaw is Timestamp
          ? createdAtRaw.toDate()
          : DateTime.now(),
    );
  }
}
