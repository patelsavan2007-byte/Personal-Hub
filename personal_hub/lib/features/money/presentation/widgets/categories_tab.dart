import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/widgets/add_button.dart';
import 'package:personal_hub/core/widgets/category_badge.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/money/presentation/widgets/pickers_sheets.dart';

class CategoriesTab extends ConsumerWidget {
  const CategoriesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(categoriesStreamProvider).asData?.value ?? const [];

    final list = all
        .where((c) => c.type == TransactionType.expense && !c.archived)
        .toList();
    final archived = all
        .where((c) => c.type == TransactionType.expense && c.archived)
        .toList();

    return Scaffold(
      body: ReorderableListView.builder(
        padding: const EdgeInsets.only(bottom: 88),
        itemCount: list.length + archived.length,
        onReorderItem: (oldIndex, newIndex) {
          if (oldIndex >= list.length || newIndex >= list.length) return;
          final updated = List<MoneyCategory>.from(list);
          final moved = updated.removeAt(oldIndex);
          updated.insert(newIndex, moved);
          ref.read(moneyControllerProvider.notifier).reorderCategories(updated);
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
            trailing: PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'edit') {
                  await showCategoryFormDialog(
                    context,
                    ref: ref,
                    existing: cat,
                    type: TransactionType.expense,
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
      floatingActionButton: AddButton(
        label: 'Category',
        onPressed: () => showCategoryFormDialog(
          context,
          ref: ref,
          type: TransactionType.expense,
          existingCategories: all,
        ),
      ),
    );
  }
}
