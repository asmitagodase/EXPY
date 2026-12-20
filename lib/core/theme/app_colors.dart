import 'package:flutter/material.dart';

/// Centralized color palette for EXPY's light fintech theme.
class AppColors {
  const AppColors._();

  // Brand & Primary
  static const Color primary = Color(0xFF1E3A8A); // Refined navy blue
  static const Color primaryLight = Color(0xFF2563EB); // Soft fintech blue
  static const Color primarySoft = Color(0xFFEFF6FF);

  // Backgrounds & Surfaces
  static const Color background = Color(0xFFF6F8FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);

  // Typography
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);

  // Semantic Colors
  static const Color success = Color(0xFF059669);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSoft = Color(0xFFFEF2F2);
  static const Color pending = Color(0xFFD97706);
  static const Color pendingSoft = Color(0xFFFFFBEB);

  // Subtle chart palette
  static const List<Color> chartPalette = [
    Color(0xFF1E3A8A),
    Color(0xFF2563EB),
    Color(0xFF3B82F6),
    Color(0xFF0EA5E9),
    Color(0xFF0D9488),
    Color(0xFF059669),
    Color(0xFFD97706),
    Color(0xFF64748B),
  ];
}
