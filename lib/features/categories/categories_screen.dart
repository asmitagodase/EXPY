import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/category_icon_badge.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_banner.dart';
import '../../models/expense_category.dart';
import '../../providers/category_provider.dart';
import 'widgets/category_form_dialog.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  Future<void> _addCategory(BuildContext context) async {
    final result = await CategoryFormDialog.show(context);
    if (result == null || !context.mounted) return;

    final created = await context.read<CategoryProvider>().addCategory(
          name: result.name,
          icon: result.icon,
        );
    if (!context.mounted) return;
    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Category "${created.name}" added')),
      );
    }
  }

  Future<void> _editCategory(
    BuildContext context,
    ExpenseCategory category,
  ) async {
    final result = await CategoryFormDialog.show(context, existing: category);
    if (result == null || !context.mounted) return;

    final updated = await context.read<CategoryProvider>().updateCategory(
          category.copyWith(name: result.name, icon: result.icon),
        );
    if (!context.mounted) return;
    if (updated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Category updated')),
      );
    }
  }

  Future<void> _handleDelete(
    BuildContext context,
    ExpenseCategory category,
  ) async {
    final provider = context.read<CategoryProvider>();
    final outcome = await provider.deleteOrExplain(category);
    if (!context.mounted) return;

    if (outcome.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(outcome.message)),
      );
      return;
    }

    // Offer archiving when transactions depend on this category.
    final archive = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cannot Delete Category'),
        content: Text(outcome.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(96, 42)),
            child: const Text('Archive'),
          ),
        ],
      ),
    );

    if (archive == true && context.mounted) {
      await provider.setArchived(category.id, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CategoryProvider>();
    final active = provider.activeCategories;
    final archived = provider.archivedCategories;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: [
          IconButton(
            tooltip: 'Add Category',
            onPressed: () => _addCategory(context),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addCategory(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Category'),
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
              children: [
                if (provider.errorMessage != null) ...[
                  ErrorBanner(
                    message: provider.errorMessage!,
                    onDismiss: provider.clearError,
                  ),
                  const SizedBox(height: 14),
                ],
                const Text(
                  'Select a category before making any UPI payment to keep your expenses neatly organized.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                if (active.isEmpty)
                  AppCard(
                    child: EmptyStateView(
                      icon: Icons.category_outlined,
                      title: 'No active categories',
                      subtitle: 'Add a custom category to organize expenses.',
                      actionLabel: 'Add Category',
                      onAction: () => _addCategory(context),
                    ),
                  )
                else
                  AppCard(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        for (int i = 0; i < active.length; i++) ...[
                          if (i > 0) const Divider(indent: 68, endIndent: 16),
                          _CategoryTile(
                            category: active[i],
                            onEdit: () => _editCategory(context, active[i]),
                            onToggleArchive: () =>
                                provider.setArchived(active[i].id, true),
                            onDelete: () => _handleDelete(context, active[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                if (archived.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Archived Categories',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                  const SizedBox(height: 10),
                  AppCard(
                    color: AppColors.surfaceMuted,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        for (int i = 0; i < archived.length; i++) ...[
                          if (i > 0) const Divider(indent: 68, endIndent: 16),
                          ListTile(
                            leading: CategoryIconBadge(
                              iconKey: archived[i].icon,
                              backgroundColor: AppColors.border,
                              iconColor: AppColors.textSecondary,
                            ),
                            title: Text(
                              archived[i].name,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            subtitle: const Text(
                              'Archived',
                              style: TextStyle(fontSize: 12),
                            ),
                            trailing: TextButton(
                              onPressed: () =>
                                  provider.setArchived(archived[i].id, false),
                              child: const Text('Restore'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.onEdit,
    required this.onToggleArchive,
    required this.onDelete,
  });

  final ExpenseCategory category;
  final VoidCallback onEdit;
  final VoidCallback onToggleArchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: CategoryIconBadge(iconKey: category.icon),
      title: Text(
        category.name,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: Text(
        category.isDefault ? 'Default category' : 'Custom category',
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.textSecondary,
        ),
      ),
      trailing: PopupMenuButton<String>(
        icon: const Icon(
          Icons.more_vert_rounded,
          color: AppColors.textSecondary,
        ),
        onSelected: (value) {
          switch (value) {
            case 'edit':
              onEdit();
            case 'archive':
              onToggleArchive();
            case 'delete':
              onDelete();
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'edit', child: Text('Edit')),
          PopupMenuItem(value: 'archive', child: Text('Archive')),
          PopupMenuItem(
            value: 'delete',
            child: Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
