import 'package:flutter/material.dart';

/// Maps string icon keys stored in Firestore to Material icons.
class IconMapper {
  const IconMapper._();

  static const Map<String, IconData> _icons = {
    'restaurant': Icons.restaurant_rounded,
    'directions_car': Icons.directions_car_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'school': Icons.school_rounded,
    'spa': Icons.spa_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'local_hospital': Icons.local_hospital_rounded,
    'category': Icons.category_rounded,
    'coffee': Icons.coffee_rounded,
    'flight': Icons.flight_rounded,
    'movie': Icons.movie_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'home': Icons.home_rounded,
    'pets': Icons.pets_rounded,
    'phone_android': Icons.phone_android_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
  };

  static const List<String> availableKeys = [
    'restaurant',
    'directions_car',
    'shopping_bag',
    'school',
    'spa',
    'receipt_long',
    'local_hospital',
    'coffee',
    'flight',
    'movie',
    'fitness_center',
    'home',
    'pets',
    'phone_android',
    'card_giftcard',
    'category',
  ];

  static IconData fromKey(String key) {
    return _icons[key] ?? Icons.category_rounded;
  }
}
