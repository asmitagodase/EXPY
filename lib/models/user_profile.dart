import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a user profile stored at `users/{userId}`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    this.profileImageUrl,
    this.openingBalance = 0.0,
    required this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String? profileImageUrl;
  final double openingBalance;
  final DateTime createdAt;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({
    String? fullName,
    String? email,
    String? profileImageUrl,
    double? openingBalance,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      openingBalance: openingBalance ?? this.openingBalance,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName.trim(),
      'email': email.trim(),
      'profileImageUrl': profileImageUrl,
      'openingBalance': openingBalance,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory UserProfile.fromMap(String id, Map<String, dynamic> map) {
    final createdAtRaw = map['createdAt'];
    final openingRaw = map['openingBalance'];
    return UserProfile(
      id: id,
      fullName: (map['fullName'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      profileImageUrl: map['profileImageUrl'] as String?,
      openingBalance: openingRaw is num ? openingRaw.toDouble() : 0.0,
      createdAt: createdAtRaw is Timestamp
          ? createdAtRaw.toDate()
          : DateTime.now(),
    );
  }
}
