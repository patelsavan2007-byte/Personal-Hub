import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/utils/icon_registry.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

/// Opens the Add/Edit Transaction screen.
Future<void> openTransactionForm(
  BuildContext context, {
  MoneyTransaction? transaction,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => TransactionFormScreen(existing: transaction),
    ),
  );
}

class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({super.key, this.existing});

  final MoneyTransaction? existing;

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  late TransactionType _type;
  late String _category;
  late DateTime _date;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? TransactionType.expense;
    _category = e?.category ?? (_type == TransactionType.expense ? 'Food' : 'Pocket money');
    _date = e?.date ?? DateTime.now();
    if (e != null) {
      final rupees = e.amountPaise ~/ 100;
      final paise = e.amountPaise % 100;
      _amountController.text =
          paise == 0 ? '$rupees' : '$rupees.${paise.toString().padLeft(2, '0')}';
    }
    _noteController.text = e?.note ?? '';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    final paise = MoneyHelpers.parseRupeesToPaise(_amountController.text);
    if (paise == null || paise <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid amount greater than 0.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    final tx = MoneyTransaction(
      id: widget.existing?.id ?? '',
      type: _type,
      amountPaise: paise,
      category: _category,
      note: _noteController.text.trim(),
      date: _date,
    );

    final failure =
        await ref.read(moneyControllerProvider.notifier).saveTransaction(tx);
    if (!mounted) return;
    setState(() => _saving = false);

    if (failure != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failure.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    await HapticFeedback.lightImpact();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    await ref.read(moneyControllerProvider.notifier).deleteTransaction(existing.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesStreamProvider).asData?.value ?? const [];
    final currencyCode =
        ref.watch(userProfileProvider).asData?.value?.settings.currency ?? 'INR';
    final symbol = AppConstants.symbolForCurrency(currencyCode);

    final filtered = categories.where((c) => c.type == _type).toList();
    final fallbackNames = _type == TransactionType.expense
        ? const ['Food', 'Travel', 'Shopping', 'Bills', 'Recharge', 'Fun', 'Other']
        : const ['Pocket money', 'Salary', 'Gift', 'Other'];

    final chipItems = filtered.isNotEmpty
        ? filtered
        : fallbackNames
            .map(
              (name) => MoneyCategory(
                id: name,
                name: name,
                iconCode: Icons.category_rounded.codePoint,
                colorValue: AppColors.moneyTint.toARGB32(),
                type: _type,
              ),
            )
            .toList();

    if (!chipItems.any((c) => c.name == _category)) {
      _category = chipItems.first.name;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit transaction' : 'Add transaction'),
        actions: [
          if (_isEditing)
            IconButton(
              onPressed: _delete,
              tooltip: 'Delete transaction',
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expenseRed),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.space16),
        children: [
          SegmentedButton<TransactionType>(
            segments: const [
              ButtonSegment(
                value: TransactionType.expense,
                label: Text('Expense'),
                icon: Icon(Icons.remove_circle_outline_rounded),
              ),
              ButtonSegment(
                value: TransactionType.income,
                label: Text('Income'),
                icon: Icon(Icons.add_circle_outline_rounded),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (sel) {
              setState(() {
                _type = sel.first;
                _category = _type == TransactionType.expense ? 'Food' : 'Pocket money';
              });
            },
          ),
          const SizedBox(height: AppConstants.space24),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: theme.textTheme.displaySmall,
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              prefixText: '$symbol ',
              hintText: '0',
              labelText: 'Amount',
            ),
          ),
          const SizedBox(height: AppConstants.space24),
          Text('Category', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.space8),
          Wrap(
            spacing: AppConstants.space8,
            runSpacing: AppConstants.space8,
            children: chipItems.map((cat) {
              final selected = cat.name == _category;
              return ChoiceChip(
                avatar: Icon(
                  IconRegistry.fromCodePoint(cat.iconCode),
                  size: 16,
                  color: Color(cat.colorValue),
                ),
                label: Text(cat.name),
                selected: selected,
                onSelected: (_) => setState(() => _category = cat.name),
              );
            }).toList(),
          ),
          const SizedBox(height: AppConstants.space24),
          Row(
            children: [
              Text('Date', style: theme.textTheme.titleMedium),
              const SizedBox(width: AppConstants.space12),
              ActionChip(
                avatar: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text(DateHelpers.formatShortDate(_date)),
                onPressed: _pickDate,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.space16),
          TextField(
            controller: _noteController,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'e.g. Lunch with friends',
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.space16),
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving...' : 'Save transaction'),
          ),
        ),
      ),
    );
  }
}
