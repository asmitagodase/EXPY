import 'package:flutter/material.dart';

import '../../models/transaction_record.dart';
import '../theme/app_colors.dart';

/// Visual badge showing Successful, Pending, or Failed transaction status.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final TransactionStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (status) {
      TransactionStatus.successful => (
          AppColors.successSoft,
          AppColors.success,
          Icons.check_circle_outline_rounded,
        ),
      TransactionStatus.pending => (
          AppColors.pendingSoft,
          AppColors.pending,
          Icons.schedule_rounded,
        ),
      TransactionStatus.failed => (
          AppColors.errorSoft,
          AppColors.error,
          Icons.cancel_outlined,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
