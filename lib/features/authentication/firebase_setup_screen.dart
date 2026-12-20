import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';

/// Shown cleanly when Firebase has not yet been connected to the project.
///
/// EXPY never invents fake Firebase credentials. Run `flutterfire configure`
/// or place `google-services.json` inside `android/app/` to activate auth and
/// Cloud Firestore.
class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({super.key, this.errorMessage});

  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.cloud_off_rounded,
                        size: 32,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Firebase Setup Required',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'EXPY uses Firebase Authentication and Cloud Firestore to '
                    'securely isolate your expenses and profile data.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  const AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SetupStep(
                          number: '1',
                          text:
                              'Create a Firebase project in the Firebase Console and enable Email/Password Authentication and Cloud Firestore.',
                        ),
                        SizedBox(height: 12),
                        _SetupStep(
                          number: '2',
                          text:
                              'Register Android app package name: com.expy.expy',
                        ),
                        SizedBox(height: 12),
                        _SetupStep(
                          number: '3',
                          text:
                              'Download google-services.json and place it in android/app/google-services.json (or run flutterfire configure).',
                        ),
                        SizedBox(height: 12),
                        _SetupStep(
                          number: '4',
                          text:
                              'Deploy firestore.rules from the project root and restart the app.',
                        ),
                      ],
                    ),
                  ),
                  if (errorMessage != null && errorMessage!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    AppCard(
                      color: AppColors.errorSoft,
                      borderColor: AppColors.error.withValues(alpha: 0.25),
                      child: Text(
                        'Startup detail: $errorMessage',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.error,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
