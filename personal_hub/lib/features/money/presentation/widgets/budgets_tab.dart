import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/category_badge.dart';
import 'package:personal_hub/core/widgets/month_switcher.dart';
import 'package:personal_hub/core/widgets/section_title.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/domain/money_calculator.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

class BudgetsTab extends ConsumerWidget {
  const BudgetsTab({super.key});

  Future<void> _editBudgetDialog(
    BuildContext context, {
    required String title,
    required int? currentPaise,
    required Future<void> Function(int? next) onSave,
  }) async {
    final ctrl = TextEditingController(
      text: currentPaise != null ? MoneyHelpers.toInputString(currentPaise) : '',
    );
    final result = await showDialog<({bool clear, int? value})>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Monthly budget (Rs)',
            hintText: 'Leave blank to remove',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          if (currentPaise != null)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop((clear: true, value: null)),
              child: const Text('Remove'),
            ),
          FilledButton(
            onPressed: () {
              final raw = ctrl.text.trim();
              if (raw.isEmpty) {
                Navigator.of(ctx).pop((clear: true, value: null));
                return;
              }
              final paise = MoneyHelpers.parseRupeesToPaise(raw);
              if (paise == null || paise <= 0) return;
              Navigator.of(ctx).pop((clear: false, value: paise));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result == null) return;
    await onSave(result.clear ? null : result.value);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final summary = ref.watch(selectedMonthSummaryProvider);
    final profile = ref.watch(userProfileProvider).asData?.value;
    final categories = (ref.watch(categoriesStreamProvider).asData?.value ?? const [])
        .where((c) => c.type == TransactionType.expense && !c.archived)
        .toList();
    final symbol = ref.watch(currencySymbolProvider);

    final spentByCatId = <String, int>{
      for (final b in summary.expenseBreakdown) b.categoryId: b.totalPaise,
    };
    final spentByCatName = <String, int>{
      for (final b in summary.expenseBreakdown) b.category.toLowerCase(): b.totalPaise,
    };

    final withBudget = categories.where((c) => (c.budgetPaise ?? 0) > 0).toList();
    final withoutBudget = categories.where((c) => (c.budgetPaise ?? 0) <= 0).toList();

    return Column(
      children: [
        MonthSwitcher(
          month: month,
          onPrevious: () =>
              ref.read(selectedMonthProvider.notifier).previousMonth(),
          onNext: () => ref.read(selectedMonthProvider.notifier).nextMonth(),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppConstants.space16),
            children: [
              const SectionTitle(title: 'Overall monthly budget'),
              const SizedBox(height: AppConstants.space8),
              _BudgetCard(
                title: 'All expenses',
                spentPaise: summary.spentPaise,
                budgetPaise: profile?.monthlyBudgetPaise,
                symbol: symbol,
                onTap: () => _editBudgetDialog(
                  context,
                  title: 'Overall monthly budget',
                  currentPaise: profile?.monthlyBudgetPaise,
                  onSave: (val) => ref
                      .read(settingsControllerProvider.notifier)
                      .updateMonthlyBudgetPaise(val),
                ),
              ),
              const SizedBox(height: AppConstants.space24),
              const SectionTitle(title: 'Category budgets'),
              const SizedBox(height: AppConstants.space8),
              if (withBudget.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppConstants.space12),
                  child: Text(
                    'No category budgets set. Tap a category below to set one.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              for (final cat in withBudget) ...[
                _BudgetCard(
                  title: cat.name,
                  iconKey: cat.iconKey,
                  colorValue: cat.colorValue,
                  spentPaise: spentByCatId[cat.id] ??
                      spentByCatName[cat.name.toLowerCase()] ??
                      0,
                  budgetPaise: cat.budgetPaise,
                  symbol: symbol,
                  onTap: () => _editBudgetDialog(
                    context,
                    title: '${cat.name} budget',
                    currentPaise: cat.budgetPaise,
                    onSave: (val) async {
                      final updated = val == null
                          ? cat.copyWith(clearBudget: true)
                          : cat.copyWith(budgetPaise: val);
                      await ref
                          .read(moneyControllerProvider.notifier)
                          .saveCategory(updated);
                    },
                  ),
                ),
                const SizedBox(height: AppConstants.space8),
              ],
              if (withoutBudget.isNotEmpty) ...[
                const SizedBox(height: AppConstants.space16),
                const SectionTitle(title: 'Add a budget'),
                const SizedBox(height: AppConstants.space8),
                for (final cat in withoutBudget)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: CategoryBadge.fromKey(
                      iconKey: cat.iconKey,
                      colorValue: cat.colorValue,
                      size: 34,
                    ),
                    title: Text(cat.name),
                    trailing: const Text('Set'),
                    onTap: () => _editBudgetDialog(
                      context,
                      title: '${cat.name} budget',
                      currentPaise: null,
                      onSave: (val) async {
                        if (val == null) return;
                        await ref
                            .read(moneyControllerProvider.notifier)
                            .saveCategory(cat.copyWith(budgetPaise: val));
                      },
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.title,
    this.iconKey,
    this.colorValue,
    required this.spentPaise,
    required this.budgetPaise,
    required this.symbol,
    required this.onTap,
  });

  final String title;
  final String? iconKey;
  final int? colorValue;
  final int spentPaise;
  final int? budgetPaise;
  final String symbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasBudget = budgetPaise != null && budgetPaise! > 0;
    final health = hasBudget
        ? MoneyCalculator.budgetHealth(spentPaise, budgetPaise!)
        : BudgetHealth.ok;
    final barColor = switch (health) {
      BudgetHealth.over => AppColors.expense(context),
      BudgetHealth.warning => AppColors.warning(context),
      BudgetHealth.ok => AppColors.accent(context),
    };
    final ratio = hasBudget ? (spentPaise / budgetPaise!).clamp(0.0, 1.0) : 0.0;
    final overPaise = hasBudget ? spentPaise - budgetPaise! : 0;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (iconKey != null && colorValue != null) ...[
                CategoryBadge.fromKey(
                  iconKey: iconKey,
                  colorValue: colorValue!,
                  size: 32,
                ),
                const SizedBox(width: AppConstants.space8),
              ],
              Expanded(
                child: Text(title, style: Theme.of(context).textTheme.titleMedium),
              ),
              Text(
                hasBudget
                    ? '${MoneyHelpers.formatPaise(spentPaise, symbol: symbol)} / ${MoneyHelpers.formatPaise(budgetPaise!, symbol: symbol)}'
                    : 'Not set (tap)',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          if (hasBudget) ...[
            const SizedBox(height: AppConstants.space8),
            LinearProgressIndicator(
              value: ratio,
              color: barColor,
              backgroundColor: AppColors.raised(context),
              minHeight: 6,
            ),
            const SizedBox(height: 6),
            Text(
              overPaise > 0
                  ? 'Over by ${MoneyHelpers.formatPaise(overPaise, symbol: symbol)}'
                  : 'Remaining: ${MoneyHelpers.formatPaise(-overPaise, symbol: symbol)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: health == BudgetHealth.ok ? null : barColor,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}
