import 'package:intl/intl.dart';

/// Formats numeric values as Indian Rupee (₹) amounts.
class CurrencyFormatter {
  const CurrencyFormatter._();

  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _compactFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static String format(double amount, {bool hideZeroDecimals = false}) {
    if (hideZeroDecimals && amount == amount.roundToDouble()) {
      return _compactFormat.format(amount);
    }
    return _inrFormat.format(amount);
  }
}
