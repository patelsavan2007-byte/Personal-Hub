import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/core/widgets/category_badge.dart';
import 'package:personal_hub/core/widgets/confirm_dialog.dart';
import 'package:personal_hub/core/widgets/segmented_tabs.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/domain/amount_calculator.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/money/presentation/widgets/pickers_sheets.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

Future<void> openTransactionForm(
  BuildContext context, {
  MoneyTransaction? transaction,
  TransactionType initialType = TransactionType.expense,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => TransactionFormScreen(
        existing: transaction,
        initialType: transaction?.type ?? initialType,
      ),
    ),
  );
}

class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({
    super.key,
    this.existing,
    this.initialType = TransactionType.expense,
  });

  final MoneyTransaction? existing;
  final TransactionType initialType;

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  late TransactionType _type;
  late String _expr;
  late DateTime _dateTime;
  final _noteCtrl = TextEditingController();
  String? _accountId;
  String? _toAccountId;
  String? _categoryId;
  String _categoryName = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.initialType;
    _expr = e != null ? AmountCalculator.paiseToExpression(e.amountPaise) : '';
    _dateTime = e?.date ?? DateTime.now();
    _noteCtrl.text = e?.note ?? '';
    _accountId = e?.accountId;
    _toAccountId = e?.toAccountId;
    _categoryId = e?.categoryId;
    _categoryName = e?.categoryName ?? '';
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _ensureDefaults(
    List<MoneyAccount> accounts,
    List<MoneyCategory> categories,
    String? defaultAcctId,
  ) {
    final activeAccts = accounts.where((a) => !a.archived).toList();
    if (_accountId == null && activeAccts.isNotEmpty) {
      final preferred = defaultAcctId != null
          ? activeAccts.where((a) => a.id == defaultAcctId).firstOrNull
          : null;
      _accountId = (preferred ?? activeAccts.first).id;
    }
    if (_type == TransactionType.transfer &&
        _toAccountId == null &&
        activeAccts.length > 1) {
      _toAccountId = activeAccts
          .firstWhere((a) => a.id != _accountId, orElse: () => activeAccts.first)
          .id;
    }
    if (_type != TransactionType.transfer) {
      final validCats =
          categories.where((c) => c.type == _type && !c.archived).toList();
      final matches = validCats.any((c) => c.id == _categoryId);
      if (!matches && validCats.isNotEmpty) {
        final byName = _categoryName.isNotEmpty
            ? validCats
                .where((c) => c.name.toLowerCase() == _categoryName.toLowerCase())
                .firstOrNull
            : null;
        final pick = byName ?? validCats.first;
        _categoryId = pick.id;
        _categoryName = pick.name;
      }
    }
  }

  void _onKey(String token) {
    if (token == '=') {
      final paise = AmountCalculator.evaluateToPaise(_expr);
      if (paise == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid expression or divide by zero.')),
        );
        return;
      }
      setState(() => _expr = AmountCalculator.paiseToExpression(paise));
      return;
    }
    setState(() => _expr = AmountCalculator.appendToken(_expr, token));
  }

  Future<void> _save() async {
    final paise = AmountCalculator.evaluateToPaise(_expr);
    if (paise == null || paise <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter an amount greater than 0.')),
      );
      return;
    }
    if (_accountId == null || _accountId!.isEmpty) return;
    if (_type == TransactionType.transfer &&
        (_toAccountId == null || _toAccountId == _accountId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose two different accounts.')),
      );
      return;
    }

    setState(() => _saving = true);
    final tx = MoneyTransaction(
      id: widget.existing?.id ?? '',
      type: _type,
      amountPaise: paise,
      accountId: _accountId!,
      toAccountId: _type == TransactionType.transfer ? _toAccountId : null,
      categoryId: _type == TransactionType.transfer ? '' : (_categoryId ?? ''),
      categoryName: _type == TransactionType.transfer ? 'Transfer' : _categoryName,
      note: _noteCtrl.text.trim(),
      date: _dateTime,
    );

    final err = await ref.read(moneyControllerProvider.notifier).saveTransaction(tx);
    if (err != null) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message)),
      );
      return;
    }

    await ref
        .read(settingsControllerProvider.notifier)
        .updateDefaultAccountId(_accountId!);
    await HapticFeedback.lightImpact();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _dateTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _dateTime.hour,
        _dateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (picked == null) return;
    setState(() {
      _dateTime = DateTime(
        _dateTime.year,
        _dateTime.month,
        _dateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsStreamProvider).asData?.value ?? const [];
    final categories = ref.watch(categoriesStreamProvider).asData?.value ?? const [];
    final balances = ref.watch(accountBalancesProvider);
    final symbol = ref.watch(currencySymbolProvider);
    final settings = ref.watch(userSettingsProvider);

    _ensureDefaults(accounts, categories, settings.defaultAccountId);

    final fromAcct = accounts.where((a) => a.id == _accountId).firstOrNull;
    final toAcct = accounts.where((a) => a.id == _toAccountId).firstOrNull;
    final cat = categories.where((c) => c.id == _categoryId).firstOrNull;
    final previewPaise = AmountCalculator.evaluateToPaise(_expr) ?? 0;
    final canSave = !_saving &&
        previewPaise > 0 &&
        _accountId != null &&
        (_type != TransactionType.transfer ||
            (_toAccountId != null && _toAccountId != _accountId));

    return Scaffold(
      appBar: AppBar(
        leading: TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        leadingWidth: 78,
        title: Text(widget.existing == null ? 'Add record' : 'Edit record'),
        actions: [
          if (widget.existing != null)
            IconButton(
              icon: Icon(Icons.delete_outline_rounded,
                  color: AppColors.expense(context)),
              onPressed: () async {
                final ok = await showConfirmDialog(
                  context,
                  title: 'Delete transaction?',
                  message: 'This removes the record permanently.',
                  confirmLabel: 'Delete',
                  destructive: true,
                );
                if (!ok) return;
                await ref
                    .read(moneyControllerProvider.notifier)
                    .deleteTransaction(widget.existing!.id);
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          TextButton(
            onPressed: canSave ? _save : null,
            child: const Text('Save'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppConstants.space16),
              children: [
                SegmentedTabs<TransactionType>(
                  options: const [
                    (value: TransactionType.income, label: 'Income'),
                    (value: TransactionType.expense, label: 'Expense'),
                    (value: TransactionType.transfer, label: 'Transfer'),
                  ],
                  selected: _type,
                  onChanged: (t) => setState(() => _type = t),
                ),
                const SizedBox(height: AppConstants.space12),
                Row(
                  children: [
                    Expanded(
                      child: _PickerButton(
                        label: _type == TransactionType.transfer
                            ? 'From'
                            : 'Account',
                        value: fromAcct?.name ?? 'Select',
                        iconKey: fromAcct?.iconKey ?? 'payments',
                        colorValue: fromAcct?.colorValue ??
                            AppColors.itemPalette[5].toARGB32(),
                        onTap: () async {
                          final picked = await showAccountPickerSheet(
                            context,
                            ref: ref,
                            accounts: accounts,
                            balances: balances,
                            currencySymbol: symbol,
                            title: _type == TransactionType.transfer
                                ? 'From account'
                                : 'Account',
                          );
                          if (picked != null) {
                            setState(() => _accountId = picked.id);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: AppConstants.space8),
                    Expanded(
                      child: _type == TransactionType.transfer
                          ? _PickerButton(
                              label: 'To',
                              value: toAcct?.name ?? 'Select',
                              iconKey: toAcct?.iconKey ?? 'account_balance',
                              colorValue: toAcct?.colorValue ??
                                  AppColors.itemPalette[8].toARGB32(),
                              onTap: () async {
                                final picked = await showAccountPickerSheet(
                                  context,
                                  ref: ref,
                                  accounts: accounts,
                                  balances: balances,
                                  currencySymbol: symbol,
                                  title: 'To account',
                                );
                                if (picked != null) {
                                  setState(() => _toAccountId = picked.id);
                                }
                              },
                            )
                          : _PickerButton(
                              label: 'Category',
                              value: cat?.name ??
                                  (_categoryName.isEmpty
                                      ? 'Select'
                                      : _categoryName),
                              iconKey: cat?.iconKey ?? 'category',
                              colorValue: cat?.colorValue ??
                                  AppColors.itemPalette[1].toARGB32(),
                              onTap: () async {
                                final picked = await showCategoryPickerSheet(
                                  context,
                                  ref: ref,
                                  allCategories: categories,
                                  type: _type,
                                );
                                if (picked != null) {
                                  setState(() {
                                    _categoryId = picked.id;
                                    _categoryName = picked.name;
                                  });
                                }
                              },
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.space12),
                TextField(
                  controller: _noteCtrl,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Add a note',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: AppConstants.space16),
                Container(
                  padding: const EdgeInsets.all(AppConstants.space12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                    border: Border.all(color: AppColors.divider(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _expr.isEmpty ? '0' : _expr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: Theme.of(context)
                                  .textTheme
                                  .displaySmall
                                  ?.copyWith(
                                    color: _type == TransactionType.income
                                        ? AppColors.income(context)
                                        : _type == TransactionType.expense
                                            ? AppColors.expense(context)
                                            : null,
                                  ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Backspace',
                            onPressed: () => _onKey('BACK'),
                            icon: const Icon(Icons.backspace_outlined),
                          ),
                        ],
                      ),
                      if (_expr.contains('+') ||
                          _expr.contains('-') ||
                          _expr.contains('*') ||
                          _expr.contains('/'))
                        Text(
                          '= ${MoneyHelpers.formatPaise(previewPaise, symbol: symbol)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _CalculatorKeypad(onKey: _onKey),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(top: BorderSide(color: AppColors.divider(context))),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      child: SizedBox(
                        height: 48,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.calendar_today_outlined, size: 16),
                            const SizedBox(width: 8),
                            Text(DateHelpers.formatShortDate(_dateTime)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(width: 1, height: 32, color: AppColors.divider(context)),
                  Expanded(
                    child: InkWell(
                      onTap: _pickTime,
                      child: SizedBox(
                        height: 48,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.schedule_rounded, size: 16),
                            const SizedBox(width: 8),
                            Text(TimeOfDay.fromDateTime(_dateTime).format(context)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.label,
    required this.value,
    required this.iconKey,
    required this.colorValue,
    required this.onTap,
  });

  final String label;
  final String value;
  final String iconKey;
  final int colorValue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(AppConstants.cardRadius),
          border: Border.all(color: AppColors.divider(context)),
        ),
        child: Row(
          children: [
            CategoryBadge.fromKey(iconKey: iconKey, colorValue: colorValue, size: 30),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalculatorKeypad extends StatelessWidget {
  const _CalculatorKeypad({required this.onKey});

  final ValueChanged<String> onKey;

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['7', '8', '9', '/'],
      ['4', '5', '6', '*'],
      ['1', '2', '3', '-'],
      ['.', '0', '=', '+'],
    ];
    final divider = AppColors.divider(context);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.raised(context),
        border: Border(top: BorderSide(color: divider)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in rows)
            Row(
              children: [
                for (final key in row)
                  Expanded(
                    child: InkWell(
                      onTap: () => onKey(key),
                      child: Container(
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border.all(color: divider, width: 0.4),
                        ),
                        child: Text(
                          key == '*'
                              ? '×'
                              : key == '/'
                                  ? '÷'
                                  : key,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: ['+', '-', '*', '/', '='].contains(key)
                                ? AppColors.accent(context)
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
