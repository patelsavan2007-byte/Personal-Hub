import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/category_badge.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';
import 'package:personal_hub/core/widgets/month_switcher.dart';
import 'package:personal_hub/core/widgets/segmented_tabs.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

class AnalysisTab extends ConsumerStatefulWidget {
  const AnalysisTab({super.key});

  @override
  ConsumerState<AnalysisTab> createState() => _AnalysisTabState();
}

class _AnalysisTabState extends ConsumerState<AnalysisTab> {
  TransactionType _mode = TransactionType.expense;

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);
    final summary = ref.watch(selectedMonthSummaryProvider);
    final categories = ref.watch(categoriesStreamProvider).asData?.value ?? const [];
    final symbol = ref.watch(currencySymbolProvider);

    final catById = {for (final c in categories) c.id: c};
    final catByName = {for (final c in categories) c.name.toLowerCase(): c};
    final breakdown = _mode == TransactionType.expense
        ? summary.expenseBreakdown
        : summary.incomeBreakdown;
    final total = _mode == TransactionType.expense
        ? summary.spentPaise
        : summary.incomePaise;

    return Column(
      children: [
        MonthSwitcher(
          month: month,
          onPrevious: () =>
              ref.read(selectedMonthProvider.notifier).previousMonth(),
          onNext: () => ref.read(selectedMonthProvider.notifier).nextMonth(),
        ),
        Padding(
          padding: const EdgeInsets.all(AppConstants.space16),
          child: SegmentedTabs<TransactionType>(
            options: const [
              (value: TransactionType.expense, label: 'Expense overview'),
              (value: TransactionType.income, label: 'Income overview'),
            ],
            selected: _mode,
            onChanged: (v) => setState(() => _mode = v),
          ),
        ),
        Expanded(
          child: breakdown.isEmpty
              ? EmptyState(
                  icon: Icons.pie_chart_outline_rounded,
                  message: _mode == TransactionType.expense
                      ? 'No expense records for this month.'
                      : 'No income records for this month.',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    AppCard(
                      child: SizedBox(
                        height: 200,
                        child: Row(
                          children: [
                            Expanded(
                              child: PieChart(
                                duration: Duration.zero,
                                PieChartData(
                                  centerSpaceRadius: 42,
                                  sectionsSpace: 2,
                                  sections: [
                                    for (var i = 0; i < breakdown.length; i++)
                                      PieChartSectionData(
                                        value: breakdown[i].totalPaise.toDouble(),
                                        color: Color(
                                          (catById[breakdown[i].categoryId] ??
                                                  catByName[breakdown[i]
                                                      .category
                                                      .toLowerCase()])
                                              ?.colorValue ??
                                              AppColors.itemPalette[
                                                      i % AppColors.itemPalette.length]
                                                  .toARGB32(),
                                        ),
                                        title: breakdown[i].percent >= 6
                                            ? '${breakdown[i].percent}%'
                                            : '',
                                        radius: 36,
                                        titleStyle: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: AppConstants.space12),
                            SizedBox(
                              width: 112,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Total',
                                      style: Theme.of(context).textTheme.bodySmall),
                                  Text(
                                    MoneyHelpers.formatPaise(total, symbol: symbol),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ],
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppConstants.space16),
                    for (var i = 0; i < breakdown.length; i++)
                      Builder(
                        builder: (_) {
                          final item = breakdown[i];
                          final cat = catById[item.categoryId] ??
                              catByName[item.category.toLowerCase()];
                          final colorVal = cat?.colorValue ??
                              AppColors
                                  .itemPalette[i % AppColors.itemPalette.length]
                                  .toARGB32();
                          return InkWell(
                            onTap: () {
                              ref.read(recordsFilterProvider.notifier).update(
                                    RecordsFilterState(
                                      type: _mode,
                                      categoryId: item.categoryId,
                                    ),
                                  );
                              ref.read(moneyTabIndexProvider.notifier).setIndex(0);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      CategoryBadge.fromKey(
                                        iconKey: cat?.iconKey ?? 'category',
                                        colorValue: colorVal,
                                        size: 34,
                                      ),
                                      const SizedBox(width: AppConstants.space12),
                                      Expanded(
                                        child: Text(
                                          item.category,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                      Text(
                                        MoneyHelpers.formatPaise(item.totalPaise,
                                            symbol: symbol),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures()
                                              ],
                                            ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        width: 38,
                                        child: Text(
                                          '${item.percent}%',
                                          textAlign: TextAlign.end,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  LinearProgressIndicator(
                                    value: item.ratio.clamp(0.0, 1.0),
                                    color: Color(colorVal),
                                    backgroundColor: AppColors.raised(context),
                                    minHeight: 5,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
