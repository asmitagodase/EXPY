import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an expense category stored at `users/{userId}/categories/{id}`.
class ExpenseCategory {
  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.icon,
    this.isDefault = false,
    this.isArchived = false,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String icon;
  final bool isDefault;
  final bool isArchived;
  final DateTime createdAt;

  ExpenseCategory copyWith({
    String? name,
    String? icon,
    bool? isDefault,
    bool? isArchived,
  }) {
    return ExpenseCategory(
      id: id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      isDefault: isDefault ?? this.isDefault,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'icon': icon,
      'isDefault': isDefault,
      'isArchived': isArchived,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ExpenseCategory.fromMap(String id, Map<String, dynamic> map) {
    final createdAtRaw = map['createdAt'];
    return ExpenseCategory(
      id: id,
      name: (map['name'] as String?) ?? 'Other',
      icon: (map['icon'] as String?) ?? 'category',
      isDefault: (map['isDefault'] as bool?) ?? false,
      isArchived: (map['isArchived'] as bool?) ?? false,
      createdAt: createdAtRaw is Timestamp
          ? createdAtRaw.toDate()
          : DateTime.now(),
    );
  }
}
