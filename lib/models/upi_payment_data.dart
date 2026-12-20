/// Parsed details extracted from a scanned UPI QR code.
class UpiPaymentData {
  const UpiPaymentData({
    required this.upiId,
    required this.payeeName,
    this.amount,
    this.transactionNote,
    this.currency = 'INR',
    this.merchantCode,
    required this.isDynamic,
    required this.rawUri,
  });

  /// Payee VPA (`pa`).
  final String upiId;

  /// Payee display name (`pn`). Falls back to the UPI ID prefix if absent.
  final String payeeName;

  /// Pre-filled payment amount (`am`) when present in a dynamic QR code.
  final double? amount;

  /// Optional transaction note (`tn`).
  final String? transactionNote;

  /// Currency code (`cu`), typically `INR`.
  final String currency;

  /// Optional merchant category code (`mc`).
  final String? merchantCode;

  /// True when the QR code contains a fixed positive amount (`am`).
  final bool isDynamic;

  /// Original raw QR payload for reference.
  final String rawUri;
}
