import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants/app_constants.dart';
import '../models/upi_app_info.dart';
import 'payment_verification_service.dart';

/// Discovers installed UPI apps and initiates UPI deep-link intents.
///
/// On Android this uses a lightweight [MethodChannel] in `MainActivity.kt` so
/// the user can pick a specific installed UPI app (Google Pay, PhonePe, Paytm,
/// BHIM, etc.) and EXPY receives the raw intent callback for safe handling.
///
/// EXPY never asks for or stores a UPI PIN or banking credentials.
class PaymentService {
  PaymentService({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(AppConstants.upiChannelName);

  final MethodChannel _channel;

  /// Well-known UPI package names prioritized in the app picker.
  static const List<String> preferredPackages = [
    'com.google.android.apps.nbu.paisa.user', // Google Pay
    'com.phonepe.app', // PhonePe
    'net.one97.paytm', // Paytm
    'in.org.npci.upiapp', // BHIM
    'in.amazon.mShop.android.shopping', // Amazon Pay
  ];

  /// Builds a standards-compliant `upi://pay` URI for payment initiation.
  Uri buildUpiUri({
    required String upiId,
    required String payeeName,
    required double amount,
    required String paymentReference,
    String? note,
  }) {
    final query = <String, String>{
      'pa': upiId.trim(),
      'pn': payeeName.trim(),
      'tr': paymentReference,
      'am': amount.toStringAsFixed(2),
      'cu': AppConstants.currencyCode,
      if (note != null && note.trim().isNotEmpty) 'tn': note.trim(),
    };
    return Uri(scheme: 'upi', host: 'pay', queryParameters: query);
  }

  /// Returns installed UPI apps capable of handling `upi://pay` intents.
  Future<List<UpiAppInfo>> getInstalledUpiApps() async {
    if (kIsWeb || !Platform.isAndroid) {
      return const [];
    }

    try {
      final result =
          await _channel.invokeMethod<List<dynamic>>('getInstalledUpiApps');
      if (result == null) return const [];

      final apps = result
          .whereType<Map<dynamic, dynamic>>()
          .map(UpiAppInfo.fromMap)
          .where((app) => app.packageName.isNotEmpty)
          .toList();

      // Sort preferred apps first while preserving alphabetical order otherwise.
      apps.sort((a, b) {
        final aIdx = preferredPackages.indexOf(a.packageName);
        final bIdx = preferredPackages.indexOf(b.packageName);
        if (aIdx != -1 && bIdx != -1) return aIdx.compareTo(bIdx);
        if (aIdx != -1) return -1;
        if (bIdx != -1) return 1;
        return a.appName.toLowerCase().compareTo(b.appName.toLowerCase());
      });

      return apps;
    } on PlatformException catch (error) {
      debugPrint('Failed to query installed UPI apps: ${error.message}');
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  /// Initiates a UPI payment using the selected app's package name.
  ///
  /// Falls back to generic `url_launcher` launch if the native Android channel
  /// is unavailable on the current platform.
  Future<UpiIntentResult> initiatePayment({
    required UpiAppInfo app,
    required String upiId,
    required String payeeName,
    required double amount,
    required String paymentReference,
    String? note,
  }) async {
    final uri = buildUpiUri(
      upiId: upiId,
      payeeName: payeeName,
      amount: amount,
      paymentReference: paymentReference,
      note: note,
    );

    if (!kIsWeb && Platform.isAndroid) {
      try {
        final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
          'launchUpiApp',
          {
            'uri': uri.toString(),
            'packageName': app.packageName,
            'txnRef': paymentReference,
          },
        );
        if (result == null) {
          return const UpiIntentResult(
            launched: false,
            errorMessage: 'No response received from the UPI launcher.',
          );
        }
        return UpiIntentResult.fromChannelMap(result);
      } on PlatformException catch (error) {
        return UpiIntentResult(
          launched: false,
          errorMessage: error.message ?? 'Could not open ${app.appName}.',
        );
      }
    }

    // Fallback for non-Android targets.
    final canOpen = await canLaunchUrl(uri);
    if (!canOpen) {
      return UpiIntentResult(
        launched: false,
        errorMessage:
            'No supported UPI app found on this device. Test UPI payments on an Android device with a UPI app installed.',
      );
    }

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    return UpiIntentResult(
      launched: opened,
      txnRef: paymentReference,
      errorMessage: opened ? null : 'Could not open the UPI application.',
    );
  }
}
