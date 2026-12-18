import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/utils/icon_registry.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/big_amount_text.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';
import 'package:personal_hub/core/widgets/error_view.dart';
import 'package:personal_hub/core/widgets/loading_view.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/core/widgets/section_header.dart';
import 'package:personal_hub/features/friends/presentation/screens/friends_tab_view.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/domain/money_calculator.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/money/presentation/screens/transaction_form_screen.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

enum MoneySegment { spending, friends }

/// Tracks active sub-tab inside Money so the contextual FAB knows what to open.
class MoneySegmentNotifier extends Notifier<MoneySegment> {
  @override
  MoneySegment build() => MoneySegment.spending;
  void select(MoneySegment segment) => state = segment;
}

final moneySegmentProvider = NotifierProvider<MoneySegmentNotifier, MoneySegment>(
  MoneySegmentNotifier.new,
);

/// Money tab containing both Spending and Friends sub-tabs.
class MoneyScreen extends ConsumerWidget {
  const MoneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final segment = ref.watch(moneySegmentProvider);
    final isOffline = ref.watch(isOfflineOrPendingProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Money'),
        actions: [
          if (isOffline)
            const Padding(
              padding: EdgeInsets.only(right: AppConstants.space16),
              child: Center(child: OfflineChip()),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.space16,
              vertical: AppConstants.space8,
            ),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<MoneySegment>(
                segments: const [
                  ButtonSegment(
                    value: MoneySegment.spending,
                    label: Text('Spending'),
                    icon: Icon(Icons.account_balance_wallet_outlined),
                  ),
                  ButtonSegment(
                    value: MoneySegment.friends,
                    label: Text('Friends'),
                    icon: Icon(Icons.people_outline_rounded),
                  ),
                ],
                selected: {segment},
                onSelectionChanged: (sel) {
                  ref.read(moneySegmentProvider.notifier).select(sel.first);
                },
              ),
            ),
          ),
          Expanded(
            child: segment == MoneySegment.spending
                ? const _SpendingTabView()
                : const FriendsTabView(),
          ),
        ],
      ),
    );
  }
}

class _SpendingTabView extends ConsumerWidget {
  const _SpendingTabView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final txAsync = ref.watch(transactionsStreamProvider);
    final categories = ref.watch(categoriesStreamProvider).asData?.value ?? const [];
    final balancePaise = ref.watch(currentBalancePaiseProvider);
    final selectedMonth = ref.watch(selectedMonthProvider);
    final summary = ref.watch(selectedMonthSummaryProvider);
    final currencyCode =
        ref.watch(userProfileProvider).asData?.value?.settings.currency ?? 'INR';
    final symbol = AppConstants.symbolForCurrency(currencyCode);

    return txAsync.when(
      loading: () => const LoadingView(),
      error: (err, _) => ErrorView(
        message: FailureMapper.fromException(err).message,
        onRetry: () => ref.invalidate(transactionsStreamProvider),
      ),
      data: (allTx) {
        final dayGroups = MoneyCalculator.groupByDay(summary.transactions);
        final catByName = {for (final c in categories) c.name: c};

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.space16,
            AppConstants.space8,
            AppConstants.space16,
            96,
          ),
          children: [
            // Current overall balance card
            AppCard(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryGradientEnd],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My money',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: AppConstants.space4),
                  BigAmountText(
                    paise: balancePaise,
                    currencySymbol: symbol,
                    colorOverride: Colors.white,
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: balancePaise < 0
                          ? const Color(0xFFFECDD3)
                          : Colors.white,
                    ),
                  ),
                  if (balancePaise < 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Balance is negative',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFFFECDD3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.space12),

            // Month switcher
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () =>
                      ref.read(selectedMonthProvider.notifier).previousMonth(),
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: 'Previous month',
                ),
                Text(
                  DateHelpers.formatMonthYear(selectedMonth),
                  style: theme.textTheme.titleMedium,
                ),
                IconButton(
                  onPressed: () =>
                      ref.read(selectedMonthProvider.notifier).nextMonth(),
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: 'Next month',
                ),
              ],
            ),

            // Month summary card
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: _SummaryColumn(
                      label: 'Spent',
                      paise: summary.spentPaise,
                      tone: AmountTone.expense,
                      showSign: true,
                      symbol: symbol,
                    ),
                  ),
                  Expanded(
                    child: _SummaryColumn(
                      label: 'Income',
                      paise: summary.incomePaise,
                      tone: AmountTone.income,
                      showSign: true,
                      symbol: symbol,
                    ),
                  ),
                  Expanded(
                    child: _SummaryColumn(
                      label: 'Net',
                      paise: summary.netPaise,
                      tone: summary.netPaise >= 0
                          ? AmountTone.income
                          : AmountTone.expense,
                      showSign: true,
                      symbol: symbol,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.space16),

            if (summary.transactions.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppConstants.space16),
                child: EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  accentColor: AppColors.moneyTint,
                  message: 'No transactions this month.',
                  actionLabel: 'Add transaction',
                  onAction: () => openTransactionForm(context),
                ),
              )
            else ...[
              // Category summary (simple progress bars)
              if (summary.categoryBreakdown.isNotEmpty) ...[
                const SectionHeader(title: 'By category'),
                const SizedBox(height: AppConstants.space8),
                AppCard(
                  child: Column(
                    children: summary.categoryBreakdown.map((item) {
                      final color = Color(
                        catByName[item.category]?.colorValue ??
                            AppColors.moneyTint.toARGB32(),
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppConstants.space12),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(item.category, style: theme.textTheme.bodyMedium),
                                Text(
                                  MoneyHelpers.formatPaise(
                                    item.totalPaise,
                                    symbol: symbol,
                                  ),
                                  style: theme.textTheme.labelLarge,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: item.ratio.clamp(0.0, 1.0),
                                minHeight: 6,
                                color: color,
                                backgroundColor: theme.dividerColor.withValues(alpha: 0.35),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: AppConstants.space16),
              ],

              // Day-grouped transaction rows
              const SectionHeader(title: 'Transactions'),
              const SizedBox(height: AppConstants.space8),
              ...dayGroups.map((group) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppConstants.space8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            DateHelpers.formatShortDate(group.date),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            MoneyHelpers.formatSignedPaise(
                              group.netPaise,
                              isPositive: group.netPaise >= 0,
                              symbol: symbol,
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: group.netPaise >= 0
                                  ? AppColors.incomeGreen
                                  : AppColors.expenseRed,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...group.items.map((tx) {
                      final cat = catByName[tx.category];
                      final color = Color(
                        cat?.colorValue ??
                            (tx.type == TransactionType.income
                                ? AppColors.incomeGreen.toARGB32()
                                : AppColors.expenseRed.toARGB32()),
                      );
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppConstants.space8),
                        child: Dismissible(
                          key: ValueKey(tx.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: AppConstants.space16),
                            decoration: BoxDecoration(
                              color: AppColors.expenseRed,
                              borderRadius:
                                  BorderRadius.circular(AppConstants.cardRadius),
                            ),
                            child: const Icon(
                              Icons.delete_rounded,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) async {
                            await ref
                                .read(moneyControllerProvider.notifier)
                                .deleteTransaction(tx.id);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Deleted ${tx.category} entry'),
                                behavior: SnackBarBehavior.floating,
                                action: SnackBarAction(
                                  label: 'Undo',
                                  onPressed: () {
                                    ref
                                        .read(moneyControllerProvider.notifier)
                                        .restoreTransaction(tx);
                                  },
                                ),
                              ),
                            );
                          },
                          child: AppCard(
                            padding: const EdgeInsets.all(AppConstants.space12),
                            onTap: () => openTransactionForm(context, transaction: tx),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.14),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    IconRegistry.fromCodePoint(
                                      cat?.iconCode ?? Icons.category_rounded.codePoint,
                                    ),
                                    color: color,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: AppConstants.space12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(tx.category, style: theme.textTheme.titleMedium),
                                      if (tx.note.isNotEmpty)
                                        Text(
                                          tx.note,
                                          style: theme.textTheme.bodySmall,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                    ],
                                  ),
                                ),
                                BigAmountText(
                                  paise: tx.amountPaise,
                                  currencySymbol: symbol,
                                  tone: tx.type == TransactionType.income
                                      ? AmountTone.income
                                      : AmountTone.expense,
                                  showSign: true,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                );
              }),
            ],
          ],
        );
      },
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  const _SummaryColumn({
    required this.label,
    required this.paise,
    required this.tone,
    required this.showSign,
    required this.symbol,
  });

  final String label;
  final int paise;
  final AmountTone tone;
  final bool showSign;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        BigAmountText(
          paise: paise,
          currencySymbol: symbol,
          tone: tone,
          showSign: showSign,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
  }
}
