import '../constants/app_constants.dart';

/// Reusable form field validators.
class Validators {
  const Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  static final RegExp _upiIdRegex = RegExp(
    r'^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z]{2,64}$',
  );

  static String? requiredField(String? value, {String label = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email address is required';
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != original) {
      return 'Passwords do not match';
    }
    return null;
  }

  static String? amount(
    String? value, {
    double maxAmount = AppConstants.maxUpiAmount,
    bool allowZero = false,
  }) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter an amount';
    }
    final cleaned = value.trim().replaceAll(',', '');
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return 'Enter a valid number';
    }
    if (allowZero ? parsed < 0 : parsed <= 0) {
      return allowZero
          ? 'Amount cannot be negative'
          : 'Amount must be greater than zero';
    }
    if (parsed > maxAmount) {
      return 'Amount exceeds limit of ₹${maxAmount.toStringAsFixed(0)}';
    }
    return null;
  }

  static bool isValidUpiId(String value) {
    return _upiIdRegex.hasMatch(value.trim());
  }
}
