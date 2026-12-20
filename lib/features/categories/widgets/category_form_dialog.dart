import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/icon_mapper.dart';
import '../../../core/utils/validators.dart';
import '../../../models/expense_category.dart';

/// Dialog result holding the user-entered category name and icon key.
class CategoryFormResult {
  const CategoryFormResult({required this.name, required this.icon});

  final String name;
  final String icon;
}

/// Simple dialog for adding or editing an expense category.
class CategoryFormDialog extends StatefulWidget {
  const CategoryFormDialog({super.key, this.existing});

  final ExpenseCategory? existing;

  static Future<CategoryFormResult?> show(
    BuildContext context, {
    ExpenseCategory? existing,
  }) {
    return showDialog<CategoryFormResult>(
      context: context,
      builder: (_) => CategoryFormDialog(existing: existing),
    );
  }

  @override
  State<CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<CategoryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _selectedIcon;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _selectedIcon = widget.existing?.icon ?? IconMapper.availableKeys.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      CategoryFormResult(
        name: _nameController.text.trim(),
        icon: _selectedIcon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Category' : 'New Category'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Category Name',
                  hintText: 'e.g. Groceries, Rent',
                ),
                validator: (value) =>
                    Validators.requiredField(value, label: 'Category name'),
              ),
              const SizedBox(height: 18),
              const Text(
                'Choose Icon',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: IconMapper.availableKeys.map((key) {
                  final selected = _selectedIcon == key;
                  return InkWell(
                    onTap: () => setState(() => _selectedIcon = key),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary
                            : AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color:
                              selected ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: Icon(
                        IconMapper.fromKey(key),
                        size: 20,
                        color:
                            selected ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(minimumSize: const Size(92, 42)),
          child: Text(isEdit ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}
