import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/core/widgets/add_button.dart';
import 'package:personal_hub/core/widgets/category_badge.dart';
import 'package:personal_hub/core/widgets/segmented_tabs.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/money/presentation/widgets/pickers_sheets.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

class CategoriesTab extends ConsumerStatefulWidget {
  const CategoriesTab({super.key});

  @override
  ConsumerState<CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends ConsumerState<CategoriesTab> {
  TransactionType _type = TransactionType.expense;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(categoriesStreamProvider).asData?.value ?? const [];
    final symbol = ref.watch(currencySymbolProvider);
    final list = all.where((c) => c.type == _type && !c.archived).toList();
    final archived = all.where((c) => c.type == _type && c.archived).toList();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppConstants.space16),
            child: SegmentedTabs<TransactionType>(
              options: const [
                (value: TransactionType.expense, label: 'Expense'),
                (value: TransactionType.income, label: 'Income'),
              ],
              selected: _type,
              onChanged: (t) => setState(() => _type = t),
            ),
          ),
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: list.length + archived.length,
              onReorderItem: (oldIndex, newIndex) {
                if (oldIndex >= list.length || newIndex >= list.length) return;
                final updated = List<MoneyCategory>.from(list);
                final moved = updated.removeAt(oldIndex);
                updated.insert(newIndex, moved);
                ref
                    .read(moneyControllerProvider.notifier)
                    .reorderCategories(updated);
              },
              itemBuilder: (ctx, i) {
                if (i >= list.length) {
                  final cat = archived[i - list.length];
                  return ListTile(
                    key: ValueKey('arch_${cat.id}'),
                    leading: CategoryBadge.fromKey(
                      iconKey: cat.iconKey,
                      colorValue: cat.colorValue,
                      size: 34,
                    ),
                    title: Text('${cat.name} (archived)'),
                    trailing: TextButton(
                      onPressed: () => ref
                          .read(moneyControllerProvider.notifier)
                          .saveCategory(cat.copyWith(archived: false)),
                      child: const Text('Restore'),
                    ),
                  );
                }
                final cat = list[i];
                return ListTile(
                  key: ValueKey(cat.id),
                  leading: CategoryBadge.fromKey(
                    iconKey: cat.iconKey,
                    colorValue: cat.colorValue,
                    size: 36,
                  ),
                  title: Text(cat.name),
                  subtitle: cat.budgetPaise != null && cat.budgetPaise! > 0
                      ? Text(
                          'Budget: ${MoneyHelpers.formatPaise(cat.budgetPaise!, symbol: symbol)}',
                        )
                      : null,
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'edit') {
                        await showCategoryFormDialog(
                          context,
                          ref: ref,
                          existing: cat,
                          type: _type,
                          existingCategories: all,
                        );
                      } else if (v == 'remove') {
                        final wasArchived = await ref
                            .read(moneyControllerProvider.notifier)
                            .archiveOrDeleteCategory(cat.id);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              wasArchived
                                  ? '${cat.name} is in use, so it was archived.'
                                  : '${cat.name} deleted.',
                            ),
                          ),
                        );
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(
                        value: 'remove',
                        child: Text('Archive or delete'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: AddButton(
        label: 'Category',
        onPressed: () => showCategoryFormDialog(
          context,
          ref: ref,
          type: _type,
          existingCategories: all,
        ),
      ),
    );
  }
}
