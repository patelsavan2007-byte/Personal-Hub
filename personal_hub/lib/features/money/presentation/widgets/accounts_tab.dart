import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/core/widgets/add_button.dart';
import 'package:personal_hub/core/widgets/amount_text.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/category_badge.dart';
import 'package:personal_hub/core/widgets/confirm_dialog.dart';
import 'package:personal_hub/core/widgets/section_title.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/money/presentation/screens/transaction_form_screen.dart';
import 'package:personal_hub/features/money/presentation/widgets/pickers_sheets.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

class AccountsTab extends ConsumerWidget {
  const AccountsTab({super.key});

  Future<void> _adjustBalance(
    BuildContext context,
    WidgetRef ref,
    MoneyAccount acct,
    int currentPaise,
    String symbol,
  ) async {
    final ctrl = TextEditingController(
      text: MoneyHelpers.toInputString(currentPaise),
    );
    final newPaise = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Adjust ${acct.name}'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Actual current balance (Rs)',
            helperText: 'Creates a balancing transaction.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = MoneyHelpers.parseRupeesToPaise(
                ctrl.text.trim(),
                allowNegative: true,
              );
              if (parsed == null) return;
              Navigator.of(ctx).pop(parsed);
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (newPaise == null || newPaise == currentPaise || !context.mounted) return;

    final diff = newPaise - currentPaise;
    final isIncome = diff > 0;
    final ok = await showConfirmDialog(
      context,
      title: 'Confirm adjustment',
      message:
          'Add ${isIncome ? 'income' : 'expense'} of ${MoneyHelpers.formatPaise(diff.abs(), symbol: symbol)} on ${acct.name}?',
      confirmLabel: 'Create entry',
    );
    if (!ok) return;

    final tx = MoneyTransaction(
      id: '',
      type: isIncome ? TransactionType.income : TransactionType.expense,
      amountPaise: diff.abs(),
      accountId: acct.id,
      categoryId: isIncome ? 'inc_other' : 'exp_other',
      categoryName: 'Other',
      note: 'Balance adjustment',
      date: DateTime.now(),
    );
    await ref.read(moneyControllerProvider.notifier).saveTransaction(tx);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsStreamProvider).asData?.value ?? const [];
    final balances = ref.watch(accountBalancesProvider);
    final total = ref.watch(currentBalancePaiseProvider);
    final symbol = ref.watch(currencySymbolProvider);

    final active = accounts.where((a) => !a.archived).toList();
    final archived = accounts.where((a) => a.archived).toList();

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total balance',
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 4),
                AmountText(
                  paise: total,
                  currencySymbol: symbol,
                  tone: total < 0 ? AmountTone.expense : AmountTone.neutral,
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: AppConstants.space12),
                OutlinedButton.icon(
                  onPressed: () => openTransactionForm(
                    context,
                    initialType: TransactionType.transfer,
                  ),
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: const Text('Transfer between accounts'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Accounts'),
          const SizedBox(height: AppConstants.space8),
          for (final acct in active) ...[
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.space12,
                vertical: AppConstants.space8,
              ),
              child: Row(
                children: [
                  CategoryBadge.fromKey(
                    iconKey: acct.iconKey,
                    colorValue: acct.colorValue,
                  ),
                  const SizedBox(width: AppConstants.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(acct.name,
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(acct.type.label,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  AmountText(
                    paise: balances[acct.id] ?? acct.openingBalancePaise,
                    currencySymbol: symbol,
                    tone: (balances[acct.id] ?? acct.openingBalancePaise) < 0
                        ? AmountTone.expense
                        : AmountTone.income,
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) async {
                      final cur = balances[acct.id] ?? acct.openingBalancePaise;
                      if (v == 'edit') {
                        await showAccountFormDialog(
                          context,
                          ref: ref,
                          existing: acct,
                          existingAccounts: accounts,
                        );
                      } else if (v == 'adjust') {
                        await _adjustBalance(context, ref, acct, cur, symbol);
                      } else if (v == 'remove') {
                        final wasArchived = await ref
                            .read(moneyControllerProvider.notifier)
                            .archiveOrDeleteAccount(acct.id);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              wasArchived
                                  ? '${acct.name} has transactions, so it was archived.'
                                  : '${acct.name} deleted.',
                            ),
                          ),
                        );
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(
                          value: 'adjust', child: Text('Adjust balance')),
                      PopupMenuItem(
                          value: 'remove', child: Text('Archive or delete')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.space8),
          ],
          if (archived.isNotEmpty) ...[
            const SizedBox(height: AppConstants.space16),
            const SectionTitle(title: 'Archived'),
            const SizedBox(height: AppConstants.space8),
            for (final acct in archived)
              ListTile(
                leading: CategoryBadge.fromKey(
                  iconKey: acct.iconKey,
                  colorValue: AppColors.secondaryText(context).toARGB32(),
                ),
                title: Text(acct.name),
                trailing: TextButton(
                  onPressed: () => ref
                      .read(moneyControllerProvider.notifier)
                      .saveAccount(acct.copyWith(archived: false)),
                  child: const Text('Restore'),
                ),
              ),
          ],
        ],
      ),
      floatingActionButton: AddButton(
        label: 'Account',
        onPressed: () => showAccountFormDialog(
          context,
          ref: ref,
          existingAccounts: accounts,
        ),
      ),
    );
  }
}
