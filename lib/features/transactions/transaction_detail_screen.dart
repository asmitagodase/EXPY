import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/category_icon_badge.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/transaction_record.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';

class TransactionDetailScreen extends StatefulWidget {
  const TransactionDetailScreen({super.key, required this.transaction});

  final TransactionRecord transaction;

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  bool _isChecking = false;

  Future<void> _recheckStatus() async {
    setState(() => _isChecking = true);
    final result = await context
        .read<TransactionProvider>()
        .recheckVerification(widget.transaction);
    if (!mounted) return;
    setState(() => _isChecking = false);

    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.explanation)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final txnProvider = context.watch<TransactionProvider>();
    final categoryProvider = context.watch<CategoryProvider>();

    // Show live Firestore snapshot when available.
    final txn = txnProvider.transactions.firstWhere(
      (t) => t.id == widget.transaction.id,
      orElse: () => widget.transaction,
    );
    final category = categoryProvider.findById(txn.categoryId);

    return Scaffold(
      appBar: AppBar(title: const Text('Transaction Details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                CategoryIconBadge(
                  iconKey: category?.icon ?? 'category',
                  size: 56,
                  iconSize: 26,
                ),
                const SizedBox(height: 14),
                Text(
                  txn.merchantName,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  txn.upiId,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  CurrencyFormatter.format(txn.amount),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 10),
                StatusBadge(status: txn.status),
              ],
            ),
          ),
          if (txn.status == TransactionStatus.pending) ...[
            const SizedBox(height: 14),
            const ErrorBanner(
              isWarning: true,
              message:
                  'Pending payments are NOT counted in your expense total or tracked balance until verified by an authorized PSP or acquirer backend.',
            ),
          ],
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              children: [
                _DetailRow(label: 'Category', value: category?.name ?? 'Other'),
                const Divider(height: 22),
                _DetailRow(
                  label: 'Date & Time',
                  value: DateFormatter.dateTime(txn.createdAt),
                ),
                const Divider(height: 22),
                _DetailRow(
                  label: 'Reference ID',
                  value: txn.paymentReference,
                ),
                if (txn.upiAppName != null && txn.upiAppName!.isNotEmpty) ...[
                  const Divider(height: 22),
                  _DetailRow(label: 'UPI App', value: txn.upiAppName!),
                ],
                if (txn.note != null && txn.note!.isNotEmpty) ...[
                  const Divider(height: 22),
                  _DetailRow(label: 'Note', value: txn.note!),
                ],
                if (txn.verificationSource != null) ...[
                  const Divider(height: 22),
                  _DetailRow(
                    label: 'Verification Source',
                    value: txn.verificationSource!,
                  ),
                ],
                if (txn.clientCallbackStatus != null &&
                    txn.clientCallbackStatus!.isNotEmpty) ...[
                  const Divider(height: 22),
                  _DetailRow(
                    label: 'App Callback (Unverified)',
                    value: txn.clientCallbackStatus!,
                  ),
                ],
              ],
            ),
          ),
          if (txn.status == TransactionStatus.pending) ...[
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _isChecking ? null : _recheckStatus,
              icon: _isChecking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
              label: const Text('Check Verification Status'),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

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
