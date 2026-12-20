import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Compact inline error or info banner used inside forms and screens.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({
    super.key,
    required this.message,
    this.isWarning = false,
    this.onDismiss,
  });

  final String message;
  final bool isWarning;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final bgColor = isWarning ? AppColors.pendingSoft : AppColors.errorSoft;
    final fgColor = isWarning ? AppColors.pending : AppColors.error;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fgColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isWarning ? Icons.info_outline_rounded : Icons.error_outline_rounded,
            size: 18,
            color: fgColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: fgColor,
                height: 1.35,
              ),
            ),
          ),
          if (onDismiss != null)
            GestureDetector(
              onTap: onDismiss,
              child: Icon(Icons.close_rounded, size: 18, color: fgColor),
            ),
        ],
      ),
    );
  }
}
