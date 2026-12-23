import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/icon_registry.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/core/widgets/amount_text.dart';
import 'package:personal_hub/core/widgets/category_badge.dart';
import 'package:personal_hub/core/widgets/color_picker.dart';
import 'package:personal_hub/core/widgets/icon_picker.dart';
import 'package:personal_hub/features/migration/domain/schema_v2_defaults.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';

/// Bottom sheet listing accounts with live balances and "Add new account".
Future<MoneyAccount?> showAccountPickerSheet(
  BuildContext context, {
  required WidgetRef ref,
  required List<MoneyAccount> accounts,
  required Map<String, int> balances,
  required String currencySymbol,
  String title = 'Select account',
}) {
  return showModalBottomSheet<MoneyAccount>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.space16),
              child: Text(title, style: Theme.of(ctx).textTheme.titleLarge),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final acct in accounts.where((a) => !a.archived))
                    ListTile(
                      leading: CategoryBadge.fromKey(
                        iconKey: acct.iconKey,
                        colorValue: acct.colorValue,
                      ),
                      title: Text(acct.name),
                      subtitle: Text(acct.type.label),
                      trailing: AmountText(
                        paise: balances[acct.id] ?? acct.openingBalancePaise,
                        currencySymbol: currencySymbol,
                        tone: (balances[acct.id] ?? acct.openingBalancePaise) < 0
                            ? AmountTone.expense
                            : AmountTone.income,
                        showSign: false,
                      ),
                      onTap: () => Navigator.of(ctx).pop(acct),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppConstants.space12),
              child: OutlinedButton.icon(
                onPressed: () async {
                  final created = await showAccountFormDialog(
                    ctx,
                    ref: ref,
                    existingAccounts: accounts,
                  );
                  if (created != null && ctx.mounted) {
                    Navigator.of(ctx).pop(created);
                  }
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add new account'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// 3-column grid category picker bottom sheet with "Add new category".
Future<MoneyCategory?> showCategoryPickerSheet(
  BuildContext context, {
  required WidgetRef ref,
  required List<MoneyCategory> allCategories,
  required TransactionType type,
}) {
  final filtered = allCategories
      .where((c) => c.type == type && !c.archived)
      .toList();

  return showModalBottomSheet<MoneyCategory>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.space16),
              child: Text(
                type == TransactionType.income
                    ? 'Income category'
                    : 'Expense category',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: GridView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.all(AppConstants.space16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: AppConstants.space12,
                  crossAxisSpacing: AppConstants.space8,
                  childAspectRatio: 1.05,
                ),
                itemCount: filtered.length,
                itemBuilder: (_, i) {
                  final cat = filtered[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                    onTap: () => Navigator.of(ctx).pop(cat),
                    child: Container(
                      padding: const EdgeInsets.all(AppConstants.space8),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.divider(ctx)),
                        borderRadius:
                            BorderRadius.circular(AppConstants.cardRadius),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CategoryBadge.fromKey(
                            iconKey: cat.iconKey,
                            colorValue: cat.colorValue,
                            size: 38,
                          ),
                          const SizedBox(height: AppConstants.space8),
                          Text(
                            cat.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppConstants.space12),
              child: OutlinedButton.icon(
                onPressed: () async {
                  final created = await showCategoryFormDialog(
                    ctx,
                    ref: ref,
                    type: type,
                    existingCategories: allCategories,
                  );
                  if (created != null && ctx.mounted) {
                    Navigator.of(ctx).pop(created);
                  }
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add new category'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Dialog to create or edit an account.
Future<MoneyAccount?> showAccountFormDialog(
  BuildContext context, {
  required WidgetRef ref,
  MoneyAccount? existing,
  required List<MoneyAccount> existingAccounts,
}) {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final openingCtrl = TextEditingController(
    text: existing != null
        ? MoneyHelpers.toInputString(existing.openingBalancePaise)
        : '0',
  );
  var type = existing?.type ?? AccountType.cash;
  var colorValue = existing?.colorValue ?? AppColors.itemPalette[5].toARGB32();
  var iconKey = existing?.iconKey ?? 'payments';

  return showDialog<MoneyAccount>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(existing == null ? 'New account' : 'Edit account'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Account name'),
              ),
              const SizedBox(height: AppConstants.space8),
              DropdownButtonFormField<AccountType>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Type'),
                items: AccountType.values
                    .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => type = v);
                },
              ),
              const SizedBox(height: AppConstants.space12),
              TextField(
                controller: openingCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Opening balance (Rs)',
                ),
              ),
              const SizedBox(height: AppConstants.space12),
              ColorPicker(
                selectedColorValue: colorValue,
                onChanged: (v) => setState(() => colorValue = v),
              ),
              const SizedBox(height: AppConstants.space12),
              IconPicker(
                selectedIconCode: IconRegistry.fromKey(iconKey).codePoint,
                accentColor: Color(colorValue),
                onChanged: (code) =>
                    setState(() => iconKey = IconRegistry.keyFromCodePoint(code)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final opening = MoneyHelpers.parseRupeesToPaise(
                openingCtrl.text.trim(),
                allowNegative: true,
              );
              if (opening == null) return;
              final acct = MoneyAccount(
                id: existing?.id ?? '',
                name: name,
                type: type,
                iconKey: iconKey,
                colorValue: colorValue,
                openingBalancePaise: opening,
                archived: existing?.archived ?? false,
                sortOrder: existing?.sortOrder ?? existingAccounts.length,
              );
              final err =
                  await ref.read(moneyControllerProvider.notifier).saveAccount(acct);
              if (!ctx.mounted) return;
              if (err != null) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text(err.message)),
                );
                return;
              }
              Navigator.of(ctx).pop(acct);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}

/// Dialog to create or edit a category, blocking case-insensitive duplicate names per type.
Future<MoneyCategory?> showCategoryFormDialog(
  BuildContext context, {
  required WidgetRef ref,
  MoneyCategory? existing,
  required TransactionType type,
  required List<MoneyCategory> existingCategories,
}) {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final budgetCtrl = TextEditingController(
    text: existing?.budgetPaise != null
        ? MoneyHelpers.toInputString(existing!.budgetPaise!)
        : '',
  );
  var colorValue = existing?.colorValue ?? AppColors.itemPalette[1].toARGB32();
  var iconKey = existing?.iconKey ?? 'category';

  return showDialog<MoneyCategory>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(existing == null ? 'New category' : 'Edit category'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Category name'),
              ),
              if (type == TransactionType.expense) ...[
                const SizedBox(height: AppConstants.space8),
                TextField(
                  controller: budgetCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Monthly budget (optional, Rs)',
                  ),
                ),
              ],
              const SizedBox(height: AppConstants.space12),
              ColorPicker(
                selectedColorValue: colorValue,
                onChanged: (v) => setState(() => colorValue = v),
              ),
              const SizedBox(height: AppConstants.space12),
              IconPicker(
                selectedIconCode: IconRegistry.fromKey(iconKey).codePoint,
                accentColor: Color(colorValue),
                onChanged: (code) =>
                    setState(() => iconKey = IconRegistry.keyFromCodePoint(code)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final norm = SchemaV2Defaults.normalizeCategoryKey(type.name, name);
              final duplicate = existingCategories.any(
                (c) =>
                    c.id != existing?.id &&
                    SchemaV2Defaults.normalizeCategoryKey(c.type.name, c.name) ==
                        norm,
              );
              if (duplicate) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('A category with that name already exists.'),
                  ),
                );
                return;
              }
              final budgetRaw = budgetCtrl.text.trim();
              final budgetPaise = budgetRaw.isEmpty
                  ? null
                  : MoneyHelpers.parseRupeesToPaise(budgetRaw);
              final cat = MoneyCategory(
                id: existing?.id ?? '',
                name: name,
                iconKey: iconKey,
                colorValue: colorValue,
                type: type,
                archived: existing?.archived ?? false,
                sortOrder: existing?.sortOrder ?? existingCategories.length,
                budgetPaise: budgetPaise,
              );
              final err = await ref
                  .read(moneyControllerProvider.notifier)
                  .saveCategory(cat);
              if (!ctx.mounted) return;
              if (err != null) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text(err.message)),
                );
                return;
              }
              Navigator.of(ctx).pop(cat);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}
