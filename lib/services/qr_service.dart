import '../core/constants/app_constants.dart';
import '../core/utils/validators.dart';
import '../models/upi_payment_data.dart';

/// Exception thrown when a scanned QR payload is not a valid UPI payment URI.
class InvalidUpiQrException implements Exception {
  const InvalidUpiQrException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Parses and validates static and dynamic NPCI UPI QR payloads.
class QrService {
  const QrService();

  /// Parses a raw QR string into [UpiPaymentData].
  ///
  /// Throws [InvalidUpiQrException] if the payload is not a valid `upi://pay`
  /// QR code or is missing a valid payee VPA (`pa`).
  UpiPaymentData parseUpiQr(String rawPayload) {
    final trimmed = rawPayload.trim();
    if (trimmed.isEmpty) {
      throw const InvalidUpiQrException('The scanned QR code is empty.');
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'upi' ||
        uri.host.toLowerCase() != 'pay') {
      throw const InvalidUpiQrException(
        'Unsupported QR code. Please scan a valid UPI payment QR code.',
      );
    }

    final params = <String, String>{};
    uri.queryParameters.forEach((key, value) {
      params[key.toLowerCase()] = value.trim();
    });

    final payeeAddress = params['pa'] ?? '';
    if (payeeAddress.isEmpty || !Validators.isValidUpiId(payeeAddress)) {
      throw const InvalidUpiQrException(
        'Invalid UPI ID found in the QR code.',
      );
    }

    final rawName = params['pn'] ?? '';
    final payeeName = rawName.isNotEmpty
        ? Uri.decodeComponent(rawName.replaceAll('+', ' '))
        : payeeAddress.split('@').first;

    final rawCurrency = (params['cu'] ?? AppConstants.currencyCode).toUpperCase();
    if (rawCurrency.isNotEmpty && rawCurrency != AppConstants.currencyCode) {
      throw InvalidUpiQrException(
        'Unsupported currency ($rawCurrency). Only INR UPI payments are supported.',
      );
    }

    double? amount;
    final rawAmount = params['am'];
    if (rawAmount != null && rawAmount.isNotEmpty) {
      final parsed = double.tryParse(rawAmount.replaceAll(',', ''));
      if (parsed == null || parsed <= 0 || parsed > AppConstants.maxUpiAmount) {
        throw const InvalidUpiQrException(
          'The amount encoded in this QR code is invalid.',
        );
      }
      amount = parsed;
    }

    final rawNote = params['tn'];
    final note = (rawNote != null && rawNote.isNotEmpty)
        ? Uri.decodeComponent(rawNote.replaceAll('+', ' '))
        : null;

    final merchantCode = params['mc'];

    return UpiPaymentData(
      upiId: payeeAddress,
      payeeName: payeeName,
      amount: amount,
      transactionNote: note,
      currency: rawCurrency.isEmpty ? AppConstants.currencyCode : rawCurrency,
      merchantCode: merchantCode?.isEmpty == true ? null : merchantCode,
      isDynamic: amount != null,
      rawUri: trimmed,
    );
  }
}
