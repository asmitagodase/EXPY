import 'package:expy/services/qr_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const qrService = QrService();

  group('QrService.parseUpiQr', () {
    test('parses a static UPI QR code without amount', () {
      const payload = 'upi://pay?pa=merchant@okaxis&pn=Fresh%20Cafe&cu=INR';
      final result = qrService.parseUpiQr(payload);

      expect(result.upiId, 'merchant@okaxis');
      expect(result.payeeName, 'Fresh Cafe');
      expect(result.amount, isNull);
      expect(result.isDynamic, isFalse);
      expect(result.currency, 'INR');
    });

    test('parses a dynamic UPI QR code with amount and note', () {
      const payload =
          'upi://pay?pa=store@ybl&pn=Book+Store&am=249.50&cu=INR&tn=Order+42';
      final result = qrService.parseUpiQr(payload);

      expect(result.upiId, 'store@ybl');
      expect(result.payeeName, 'Book Store');
      expect(result.amount, 249.50);
      expect(result.isDynamic, isTrue);
      expect(result.transactionNote, 'Order 42');
    });

    test('falls back to UPI ID prefix when payee name is omitted', () {
      const payload = 'upi://pay?pa=bakery.shop@upi';
      final result = qrService.parseUpiQr(payload);

      expect(result.payeeName, 'bakery.shop');
      expect(result.isDynamic, isFalse);
    });

    test('throws on non-UPI QR payload', () {
      expect(
        () => qrService.parseUpiQr('https://example.com/pay'),
        throwsA(isA<InvalidUpiQrException>()),
      );
    });

    test('throws on invalid UPI ID', () {
      expect(
        () => qrService.parseUpiQr('upi://pay?pa=not-a-valid-vpa'),
        throwsA(isA<InvalidUpiQrException>()),
      );
    });

    test('throws on unsupported currency', () {
      expect(
        () => qrService.parseUpiQr('upi://pay?pa=shop@upi&cu=USD'),
        throwsA(isA<InvalidUpiQrException>()),
      );
    });

    test('throws on zero or negative encoded amount', () {
      expect(
        () => qrService.parseUpiQr('upi://pay?pa=shop@upi&am=0'),
        throwsA(isA<InvalidUpiQrException>()),
      );
      expect(
        () => qrService.parseUpiQr('upi://pay?pa=shop@upi&am=-50'),
        throwsA(isA<InvalidUpiQrException>()),
      );
    });
  });
}
