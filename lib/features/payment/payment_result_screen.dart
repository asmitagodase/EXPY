import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/transaction_record.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';

/// Displays the post-initiation payment status safely and transparently.
class PaymentResultScreen extends StatelessWidget {
  const PaymentResultScreen({super.key, required this.outcome});

  final PaymentFlowOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final record = outcome.record;
    final verification = outcome.verification;
    final categoryName =
        context.read<CategoryProvider>().nameForId(record.categoryId);

    final (IconData icon, Color color, Color bg, String heading) =
        switch (record.status) {
      TransactionStatus.successful => (
          Icons.check_circle_rounded,
          AppColors.success,
          AppColors.successSoft,
          'Payment Verified',
        ),
      TransactionStatus.failed => (
          Icons.cancel_rounded,
          AppColors.error,
          AppColors.errorSoft,
          'Payment Not Initiated',
        ),
      TransactionStatus.pending => (
          Icons.schedule_rounded,
          AppColors.pending,
          AppColors.pendingSoft,
          'Payment Pending Verification',
        ),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Status'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                    child: Icon(icon, size: 36, color: color),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    heading,
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    CurrencyFormatter.format(record.amount),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 10),
                  StatusBadge(status: record.status),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ErrorBanner(
              isWarning: record.status == TransactionStatus.pending,
              message: verification.explanation,
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                children: [
                  _ResultRow(label: 'Merchant', value: record.merchantName),
                  const Divider(height: 22),
                  _ResultRow(label: 'UPI ID', value: record.upiId),
                  const Divider(height: 22),
                  _ResultRow(label: 'Category', value: categoryName),
                  const Divider(height: 22),
                  _ResultRow(
                    label: 'Reference',
                    value: record.paymentReference,
                  ),
                  const Divider(height: 22),
                  _ResultRow(
                    label: 'Initiated',
                    value: DateFormatter.dateTime(record.createdAt),
                  ),
                  if (record.upiAppName != null) ...[
                    const Divider(height: 22),
                    _ResultRow(label: 'UPI App', value: record.upiAppName!),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Back to Dashboard',
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
