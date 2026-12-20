import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_options.dart';

/// Holds the startup result of initializing Firebase.
class FirebaseBootstrapResult {
  const FirebaseBootstrapResult({
    required this.isInitialized,
    this.errorMessage,
  });

  final bool isInitialized;
  final String? errorMessage;
}

/// Initializes Firebase using the generated FlutterFire configuration.
class FirebaseBootstrap {
  const FirebaseBootstrap._();

  static Future<FirebaseBootstrapResult> initialize() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      debugPrint('Firebase initialized successfully!');

      return const FirebaseBootstrapResult(isInitialized: true);
    } catch (error, stackTrace) {
      debugPrint('Firebase initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      return FirebaseBootstrapResult(
        isInitialized: false,
        errorMessage: error.toString(),
      );
    }
  }
}
