import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/widgets/add_button.dart';
import 'package:personal_hub/core/widgets/amount_text.dart';
import 'package:personal_hub/core/widgets/category_badge.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';
import 'package:personal_hub/core/widgets/error_view.dart';
import 'package:personal_hub/core/widgets/loading_view.dart';
import 'package:personal_hub/core/widgets/month_switcher.dart';
import 'package:personal_hub/core/widgets/summary_row.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/domain/money_calculator.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/money/presentation/screens/transaction_form_screen.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

class RecordsTab extends ConsumerStatefulWidget {
  const RecordsTab({super.key});

  @override
  ConsumerState<RecordsTab> createState() => _RecordsTabState();
}

class _RecordsTabState extends ConsumerState<RecordsTab> {
  late final TextEditingController _searchCtrl;
  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(
      text: ref.read(recordsFilterProvider).search,
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openFilterSheet(
    BuildContext context,
    List<MoneyAccount> accounts,
    List<MoneyCategory> categories,
  ) {
    final current = ref.read(recordsFilterProvider);

    var acctId = current.accountId;
    var catId = current.categoryId;

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.space16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Filter records',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: AppConstants.space12),
                DropdownButtonFormField<String?>(
                  initialValue: acctId,
                  decoration: const InputDecoration(labelText: 'Account'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('All accounts'),
                    ),
                    ...accounts.map(
                      (a) => DropdownMenuItem(value: a.id, child: Text(a.name)),
                    ),
                  ],
                  onChanged: (v) => setSheet(() => acctId = v),
                ),
                const SizedBox(height: AppConstants.space8),
                DropdownButtonFormField<String?>(
                  initialValue: catId,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('All categories'),
                    ),
                    ...categories.map(
                      (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ),
                  ],
                  onChanged: (v) => setSheet(() => catId = v),
                ),
                const SizedBox(height: AppConstants.space16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          ref.read(recordsFilterProvider.notifier).clear();
                          _searchCtrl.clear();
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Clear'),
                      ),
                    ),
                    const SizedBox(width: AppConstants.space8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          ref
                              .read(recordsFilterProvider.notifier)
                              .update(
                                RecordsFilterState(
                                  accountId: acctId,
                                  categoryId: catId,
                                  search: _searchCtrl.text.trim(),
                                ),
                              );
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Apply'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);
    final summary = ref.watch(selectedMonthSummaryProvider);
    final txAsync = ref.watch(transactionsStreamProvider);
    final accounts =
        ref.watch(accountsStreamProvider).asData?.value ?? const [];
    final categories =
        (ref.watch(categoriesStreamProvider).asData?.value ?? const [])
            .where((c) => c.type == TransactionType.expense)
            .toList();
    final filter = ref.watch(recordsFilterProvider);
    final symbol = ref.watch(currencySymbolProvider);

    final acctById = {
      for (final a in [...accounts, ...spendingAccounts]) a.id: a,
    };
    final catById = {for (final c in categories) c.id: c};
    final catByName = {for (final c in categories) c.name.toLowerCase(): c};

    return Scaffold(
      body: Column(
        children: [
          MonthSwitcher(
            month: month,
            onPrevious: () =>
                ref.read(selectedMonthProvider.notifier).previousMonth(),
            onNext: () => ref.read(selectedMonthProvider.notifier).nextMonth(),
            onFilter: () =>
                _openFilterSheet(context, spendingAccounts, categories),
            filterActive: filter.hasActiveFilters,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search notes or category',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                isDense: true,
                suffixIcon: filter.search.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          ref
                              .read(recordsFilterProvider.notifier)
                              .update(filter.copyWith(search: ''));
                        },
                      )
                    : null,
              ),
              onChanged: (q) => ref
                  .read(recordsFilterProvider.notifier)
                  .update(filter.copyWith(search: q)),
            ),
          ),
          if (txAsync.hasValue)
            SummaryRow(
              currencySymbol: symbol,
              items: [
                SummaryItem(
                  label: 'Spent',
                  paise: summary.spentPaise,
                  tone: AmountTone.expense,
                ),
                for (final account in spendingAccounts)
                  SummaryItem(
                    label: account.name,
                    paise: summary.transactions
                        .where(
                          (tx) =>
                              tx.type == TransactionType.expense &&
                              tx.accountId == account.id,
                        )
                        .fold<int>(0, (sum, tx) => sum + tx.amountPaise),
                    tone: AmountTone.neutral,
                  ),
              ],
            ),
          const Divider(height: 1),
          Expanded(
            child: txAsync.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(
                message: FailureMapper.fromException(e).message,
                onRetry: () => ref.invalidate(transactionsStreamProvider),
              ),
              data: (_) {
                final filtered = MoneyCalculator.filterTransactions(
                  summary.transactions,
                  type: TransactionType.expense,
                  accountId: filter.accountId,
                  categoryId: filter.categoryId,
                  search: filter.search,
                );
                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.receipt_long_outlined,
                    message: filter.hasActiveFilters
                        ? 'No records match your filters for this month.'
                        : 'No expenses for ${DateHelpers.formatMonthYear(month)}.',
                    actionLabel: filter.hasActiveFilters
                        ? 'Clear filters'
                        : 'Add expense',
                    onAction: () {
                      if (filter.hasActiveFilters) {
                        _searchCtrl.clear();
                        ref.read(recordsFilterProvider.notifier).clear();
                      } else {
                        openTransactionForm(context);
                      }
                    },
                  );
                }

                final groups = MoneyCalculator.groupByDay(filtered);
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: groups.length,
                  itemBuilder: (_, gi) {
                    final g = groups[gi];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.space16,
                            vertical: AppConstants.space8,
                          ),
                          color: AppColors.raised(context),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                DateHelpers.formatDayHeader(g.date),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              AmountText(
                                paise: g.netPaise,
                                currencySymbol: symbol,
                                tone: AmountTone.expense,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        for (final tx in g.items)
                          _TransactionRow(
                            tx: tx,
                            acct: acctById[tx.accountId],
                            cat:
                                catById[tx.categoryId] ??
                                catByName[tx.categoryName.toLowerCase()],
                            symbol: symbol,
                            onTap: () =>
                                openTransactionForm(context, transaction: tx),
                            onDelete: () async {
                              await ref
                                  .read(moneyControllerProvider.notifier)
                                  .deleteTransaction(tx.id);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text('Record deleted'),
                                  action: SnackBarAction(
                                    label: 'Undo',
                                    onPressed: () => ref
                                        .read(moneyControllerProvider.notifier)
                                        .restoreTransaction(tx),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: AddButton(
        label: 'Expense',
        onPressed: () => openTransactionForm(context),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.tx,
    required this.acct,
    required this.cat,
    required this.symbol,
    required this.onTap,
    required this.onDelete,
  });

  final MoneyTransaction tx;
  final MoneyAccount? acct;
  final MoneyCategory? cat;
  final String symbol;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(tx.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.expense(context),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppConstants.space16),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.space16,
            vertical: AppConstants.space12,
          ),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.divider(context), width: 0.7),
            ),
          ),
          child: Row(
            children: [
              CategoryBadge.fromKey(
                iconKey: cat?.iconKey ?? 'category',
                colorValue:
                    cat?.colorValue ?? AppColors.itemPalette[10].toARGB32(),
              ),
              const SizedBox(width: AppConstants.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cat?.name ?? tx.categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (acct != null) ...[
                          AccountBadge(
                            name: acct!.name,
                            iconKey: acct!.iconKey,
                            colorValue: acct!.colorValue,
                          ),
                          if (tx.note.isNotEmpty) const SizedBox(width: 8),
                        ],
                        if (tx.note.isNotEmpty)
                          Expanded(
                            child: Text(
                              tx.note,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppConstants.space8),
              AmountText(
                paise: tx.amountPaise,
                currencySymbol: symbol,
                tone: AmountTone.expense,
                showSign: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
