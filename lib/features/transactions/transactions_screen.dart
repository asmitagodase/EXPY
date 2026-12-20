import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/category_icon_badge.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/transaction_record.dart';
import '../../providers/category_provider.dart';
import '../../providers/income_provider.dart';
import '../../providers/transaction_provider.dart';
import '../income/add_income_sheet.dart';
import 'transaction_detail_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  TransactionStatus? _statusFilter;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          IconButton(
            tooltip: 'Add Income',
            onPressed: () => AddIncomeSheet.show(context),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 2.5,
          tabs: const [
            Tab(text: 'Payments'),
            Tab(text: 'Income'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _PaymentsTab(
            selectedStatus: _statusFilter,
            onFilterChanged: (status) =>
                setState(() => _statusFilter = status),
          ),
          const _IncomeTab(),
        ],
      ),
    );
  }
}

class _PaymentsTab extends StatelessWidget {
  const _PaymentsTab({
    required this.selectedStatus,
    required this.onFilterChanged,
  });

  final TransactionStatus? selectedStatus;
  final ValueChanged<TransactionStatus?> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final txnProvider = context.watch<TransactionProvider>();
    final categoryProvider = context.watch<CategoryProvider>();

    final filtered = selectedStatus == null
        ? txnProvider.transactions
        : txnProvider.transactions
            .where((t) => t.status == selectedStatus)
            .toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              _FilterChipItem(
                label: 'All',
                selected: selectedStatus == null,
                onTap: () => onFilterChanged(null),
              ),
              const SizedBox(width: 8),
              _FilterChipItem(
                label: 'Successful',
                selected: selectedStatus == TransactionStatus.successful,
                onTap: () => onFilterChanged(TransactionStatus.successful),
              ),
              const SizedBox(width: 8),
              _FilterChipItem(
                label: 'Pending',
                selected: selectedStatus == TransactionStatus.pending,
                onTap: () => onFilterChanged(TransactionStatus.pending),
              ),
              const SizedBox(width: 8),
              _FilterChipItem(
                label: 'Failed',
                selected: selectedStatus == TransactionStatus.failed,
                onTap: () => onFilterChanged(TransactionStatus.failed),
              ),
            ],
          ),
        ),
        Expanded(
          child: txnProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? EmptyStateView(
                      icon: Icons.receipt_long_outlined,
                      title: selectedStatus == null
                          ? 'No payments recorded'
                          : 'No ${selectedStatus!.label.toLowerCase()} payments',
                      subtitle: selectedStatus == null
                          ? 'Payments initiated via Scan QR / Pay will appear here.'
                          : 'Try switching the status filter above.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final txn = filtered[index];
                        final category =
                            categoryProvider.findById(txn.categoryId);
                        return AppCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    TransactionDetailScreen(transaction: txn),
                              ),
                            );
                          },
                          child: Row(
                            children: [
                              CategoryIconBadge(
                                iconKey: category?.icon ?? 'category',
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      txn.merchantName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${category?.name ?? 'Other'} • ${DateFormatter.relativeDateTime(txn.createdAt)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '-${CurrencyFormatter.format(txn.amount, hideZeroDecimals: true)}',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: txn.status ==
                                              TransactionStatus.successful
                                          ? AppColors.error
                                          : AppColors.textPrimary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  StatusBadge(status: txn.status),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class _IncomeTab extends StatelessWidget {
  const _IncomeTab();

  @override
  Widget build(BuildContext context) {
    final incomeProvider = context.watch<IncomeProvider>();

    if (incomeProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (incomeProvider.incomeList.isEmpty) {
      return EmptyStateView(
        icon: Icons.south_west_rounded,
        title: 'No income entries yet',
        subtitle:
            'Add salary, pocket money, or other income to keep your tracked balance accurate.',
        actionLabel: 'Add Income',
        onAction: () => AddIncomeSheet.show(context),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      itemCount: incomeProvider.incomeList.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = incomeProvider.incomeList[index];
        return AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.successSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.south_west_rounded,
                  color: AppColors.success,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormatter.shortDate(item.date),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (item.note != null && item.note!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.note!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                '+${CurrencyFormatter.format(item.amount, hideZeroDecimals: true)}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              IconButton(
                tooltip: 'Delete income',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                  color: AppColors.textMuted,
                ),
                onPressed: () async {
                  await incomeProvider.deleteIncome(item.id);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primarySoft,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.border,
      ),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: selected ? AppColors.primary : AppColors.textSecondary,
      ),
    );
  }
}
