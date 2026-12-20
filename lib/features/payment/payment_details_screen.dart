import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/icon_mapper.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/upi_payment_data.dart';
import '../../providers/category_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../services/preferences_service.dart';
import '../categories/widgets/category_form_dialog.dart';
import 'payment_result_screen.dart';
import 'widgets/upi_app_picker_sheet.dart';

/// Step 4–6 of the EXPY payment workflow:
/// confirm amount -> select category -> pick installed UPI app -> initiate.
class PaymentDetailsScreen extends StatefulWidget {
  const PaymentDetailsScreen({super.key, required this.paymentData});

  final UpiPaymentData paymentData;

  @override
  State<PaymentDetailsScreen> createState() => _PaymentDetailsScreenState();
}

class _PaymentDetailsScreenState extends State<PaymentDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _preferencesService = PreferencesService();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  String? _selectedCategoryId;
  String? _errorMessage;
  String? _paymentReference;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.paymentData.amount != null
          ? widget.paymentData.amount!.toStringAsFixed(2)
          : '',
    );
    _noteController = TextEditingController(
      text: widget.paymentData.transactionNote ?? '',
    );
    _loadLastCategory();
  }

  Future<void> _loadLastCategory() async {
    final lastId = await _preferencesService.getLastCategoryId();
    if (!mounted || lastId == null) return;
    final exists = context
        .read<CategoryProvider>()
        .activeCategories
        .any((c) => c.id == lastId);
    if (exists && _selectedCategoryId == null) {
      setState(() => _selectedCategoryId = lastId);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _addCustomCategory() async {
    final result = await CategoryFormDialog.show(context);
    if (result == null || !mounted) return;

    final created = await context.read<CategoryProvider>().addCategory(
          name: result.name,
          icon: result.icon,
        );
    if (created != null && mounted) {
      setState(() {
        _selectedCategoryId = created.id;
        _errorMessage = null;
      });
    }
  }

  Future<void> _proceedToUpiApp() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final amount =
        double.tryParse(_amountController.text.trim().replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      setState(() => _errorMessage = 'Please enter a valid payment amount.');
      return;
    }

    if (_selectedCategoryId == null) {
      setState(
        () => _errorMessage =
            'Please select an expense category before initiating payment.',
      );
      return;
    }

    setState(() => _errorMessage = null);

    final txnProvider = context.read<TransactionProvider>();
    final apps = await txnProvider.getInstalledUpiApps();
    final preferredPackage = await _preferencesService.getLastSelectedUpiApp();

    if (!mounted) return;
    final selectedApp = await UpiAppPickerSheet.show(
      context,
      apps: apps,
      preferredPackageName: preferredPackage,
    );

    if (selectedApp == null || !mounted) return;

    await _preferencesService.setLastSelectedUpiApp(selectedApp.packageName);
    await _preferencesService.setLastCategoryId(_selectedCategoryId!);

    // Reuse the same reference per screen session to protect against accidental
    // double-tap duplicates.
    _paymentReference ??= txnProvider.generatePaymentReference();

    final outcome = await txnProvider.initiateAndRecordPayment(
      app: selectedApp,
      upiId: widget.paymentData.upiId,
      merchantName: widget.paymentData.payeeName,
      amount: amount,
      categoryId: _selectedCategoryId!,
      note: _noteController.text,
      existingReference: _paymentReference,
    );

    if (!mounted) return;
    if (outcome == null) {
      setState(() {
        _errorMessage =
            txnProvider.errorMessage ?? 'Unable to initiate payment.';
      });
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PaymentResultScreen(outcome: outcome),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>().activeCategories;
    final isProcessing =
        context.watch<TransactionProvider>().isProcessingPayment;

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Details')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            // Merchant Card
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.paymentData.payeeName,
                          style: Theme.of(context).textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.paymentData.upiId,
                          style: Theme.of(context).textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.paymentData.isDynamic ? 'Dynamic QR' : 'Static QR',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (_errorMessage != null) ...[
              ErrorBanner(
                message: _errorMessage!,
                onDismiss: () => setState(() => _errorMessage = null),
              ),
              const SizedBox(height: 16),
            ],
            // Step 1: Enter or confirm amount
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '1. Enter Amount',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    readOnly: widget.paymentData.isDynamic,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(
                        Icons.currency_rupee_rounded,
                        size: 26,
                        color: AppColors.primary,
                      ),
                      hintText: '0.00',
                    ),
                    validator: Validators.amount,
                  ),
                  if (widget.paymentData.isDynamic) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Amount was prefilled from this dynamic merchant QR code.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Step 2: Select expense category
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        '2. Select Expense Category',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _addCustomCategory,
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Custom'),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 32),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (categories.isEmpty)
                    const Text(
                      'No categories available. Tap Custom to add one.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((category) {
                        final selected = _selectedCategoryId == category.id;
                        return ChoiceChip(
                          avatar: Icon(
                            IconMapper.fromKey(category.icon),
                            size: 16,
                            color: selected ? Colors.white : AppColors.primary,
                          ),
                          label: Text(category.name),
                          selected: selected,
                          onSelected: (_) {
                            setState(() {
                              _selectedCategoryId = category.id;
                              _errorMessage = null;
                            });
                          },
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surfaceMuted,
                          side: BorderSide(
                            color:
                                selected ? AppColors.primary : AppColors.border,
                          ),
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color:
                                selected ? Colors.white : AppColors.textPrimary,
                          ),
                          checkmarkColor: Colors.white,
                          showCheckmark: false,
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Optional note
            AppCard(
              padding: const EdgeInsets.all(18),
              child: AppTextField(
                controller: _noteController,
                label: 'Note (Optional)',
                hint: 'e.g. Lunch with friends',
                maxLines: 2,
              ),
            ),
            const SizedBox(height: 14),
            const ErrorBanner(
              isWarning: true,
              message:
                  'Payments remain Pending until verified by an authorized PSP/backend. EXPY never collects your UPI PIN.',
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Choose UPI App & Pay',
              icon: Icons.lock_outline_rounded,
              isLoading: isProcessing,
              onPressed: _proceedToUpiApp,
            ),
          ],
        ),
      ),
    );
  }
}
