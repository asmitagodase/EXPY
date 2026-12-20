import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/category_icon_badge.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../providers/auth_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/income_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/user_provider.dart';
import '../income/add_income_sheet.dart';
import '../payment/qr_scanner_screen.dart';
import '../transactions/transaction_detail_screen.dart';
import 'widgets/balance_summary_card.dart';
import 'widgets/mini_spending_chart.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onViewAllTransactions,
  });

  final VoidCallback onViewAllTransactions;

  Future<void> _showOpeningBalanceDialog(
    BuildContext context,
    double currentValue,
  ) async {
    final controller = TextEditingController(
      text: currentValue.toStringAsFixed(2),
    );
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Opening Tracked Balance'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Set the starting amount for your tracker. Closing balance is calculated as Opening + Income − Verified Expenses.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: controller,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Opening Balance (₹)',
                  prefixIcon: Icon(Icons.currency_rupee_rounded),
                ),
                validator: (value) => Validators.amount(
                  value,
                  maxAmount: 100000000,
                  allowZero: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            style: ElevatedButton.styleFrom(minimumSize: const Size(88, 42)),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final parsed =
          double.tryParse(controller.text.trim().replaceAll(',', '')) ?? 0.0;
      await context.read<UserProvider>().updateOpeningBalance(parsed);
    }
    controller.dispose();
  }

  void _openScanner(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const QrScannerScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authUser = context.watch<AppAuthProvider>().firebaseUser;
    final userProvider = context.watch<UserProvider>();
    final incomeProvider = context.watch<IncomeProvider>();
    final txnProvider = context.watch<TransactionProvider>();
    final categoryProvider = context.watch<CategoryProvider>();

    final summary = DashboardSummary(
      openingBalance: userProvider.openingBalance,
      totalIncome: incomeProvider.totalIncome,
      totalExpenses: txnProvider.totalExpenses,
    );

    final fullName = (userProvider.profile?.fullName.isNotEmpty ?? false)
        ? userProvider.profile!.fullName
        : (authUser?.displayName ?? 'there');
    final firstName = fullName.trim().split(RegExp(r'\s+')).first;

    final recentTransactions = txnProvider.transactions.take(5).toList();
    final pendingCount = txnProvider.pendingCount;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Welcome back,',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        firstName,
                        style: Theme.of(context).textTheme.headlineSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            BalanceSummaryCard(
              summary: summary,
              onEditOpeningBalance: () => _showOpeningBalanceDialog(
                context,
                userProvider.openingBalance,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: () => _openScanner(context),
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 22),
                    label: const Text('Scan QR / Pay'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryLight,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: () => AddIncomeSheet.show(context),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Income'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.success,
                      side: BorderSide(
                        color: AppColors.success.withValues(alpha: 0.35),
                      ),
                      minimumSize: const Size(0, 54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (pendingCount > 0) ...[
              const SizedBox(height: 14),
              AppCard(
                color: AppColors.pendingSoft,
                borderColor: AppColors.pending.withValues(alpha: 0.3),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                onTap: onViewAllTransactions,
                child: Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 19,
                      color: AppColors.pending,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '$pendingCount pending ${pendingCount == 1 ? 'payment is' : 'payments are'} excluded from expenses until verified.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.pending,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.pending,
                    ),
                  ],
                ),
              ),
            ],
            if (summary.totalIncome > 0 || summary.totalExpenses > 0) ...[
              const SizedBox(height: 18),
              MiniSpendingChart(
                totalIncome: summary.totalIncome,
                totalExpenses: summary.totalExpenses,
              ),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                Text(
                  'Recent Transactions',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                if (txnProvider.transactions.isNotEmpty)
                  TextButton(
                    onPressed: onViewAllTransactions,
                    child: const Text('View All'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (txnProvider.isLoading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (recentTransactions.isEmpty)
              AppCard(
                padding: const EdgeInsets.all(8),
                child: EmptyStateView(
                  icon: Icons.qr_code_2_rounded,
                  title: 'No transactions yet',
                  subtitle:
                      'Scan a merchant UPI QR code to categorize and initiate your first payment.',
                  actionLabel: 'Scan QR / Pay',
                  onAction: () => _openScanner(context),
                ),
              )
            else
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (int i = 0; i < recentTransactions.length; i++) ...[
                      if (i > 0) const Divider(indent: 68, endIndent: 16),
                      Builder(
                        builder: (context) {
                          final txn = recentTransactions[i];
                          final category =
                              categoryProvider.findById(txn.categoryId);
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            leading: CategoryIconBadge(
                              iconKey: category?.icon ?? 'category',
                            ),
                            title: Text(
                              txn.merchantName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                '${category?.name ?? 'Other'} • ${DateFormatter.relativeDateTime(txn.createdAt)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '-${CurrencyFormatter.format(txn.amount, hideZeroDecimals: true)}',
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 3),
                                StatusBadge(status: txn.status),
                              ],
                            ),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => TransactionDetailScreen(
                                    transaction: txn,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
