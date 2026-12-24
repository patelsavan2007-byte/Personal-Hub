import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/core/widgets/amount_text.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/confirm_dialog.dart';
import 'package:personal_hub/features/friends/data/models/friend_models.dart';
import 'package:personal_hub/features/friends/domain/friend_calculator.dart';
import 'package:personal_hub/features/friends/presentation/providers/friends_providers.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';
import 'package:share_plus/share_plus.dart';

Future<void> openFriendDetail(BuildContext context, Friend friend) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => FriendDetailScreen(friendId: friend.id),
    ),
  );
}

class FriendDetailScreen extends ConsumerWidget {
  const FriendDetailScreen({super.key, required this.friendId});

  final String friendId;

  Future<void> _exportStatement(
    BuildContext context,
    Friend friend,
    List<FriendEntry> entries,
  ) async {
    try {
      final csv = FriendCalculator.buildStatementCsv(
        friend: friend,
        entries: entries,
      );
      final dir = await getTemporaryDirectory();
      final safeName = friend.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File('${dir.path}/${safeName}_statement.csv');
      await file.writeAsString(csv);
      await SharePlus.instance.share(
        ShareParams(
          text: 'Ledger statement for ${friend.name}',
          files: [XFile(file.path)],
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not export statement.')),
        );
      }
    }
  }

  Future<void> _showEntryDialog(
    BuildContext context,
    WidgetRef ref, {
    required String friendId,
    required FriendEntryType initialType,
    FriendEntry? existing,
  }) async {
    var amount = existing == null
        ? ''
        : MoneyHelpers.toInputString(existing.amountPaise);
    var note = existing?.note ?? '';
    var date = existing?.date ?? DateTime.now();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          scrollable: true,
          title: Text(existing == null ? initialType.label : 'Edit entry'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: amount,
                onChanged: (value) => amount = value,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Amount (Rs)'),
              ),
              const SizedBox(height: AppConstants.space8),
              TextFormField(
                initialValue: note,
                onChanged: (value) => note = value,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  counterText: '',
                ),
              ),
              const SizedBox(height: AppConstants.space8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (ctx.mounted && picked != null) {
                      setState(() {
                        date = DateTime(
                          picked.year,
                          picked.month,
                          picked.day,
                          date.hour,
                          date.minute,
                        );
                      });
                    }
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(DateHelpers.formatShortDate(date)),
                ),
              ),
            ],
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () async {
                  await ref
                      .read(friendsControllerProvider.notifier)
                      .deleteEntry(friendId, existing.id);
                  if (ctx.mounted) Navigator.of(ctx).pop(false);
                },
                child: Text(
                  'Delete',
                  style: TextStyle(color: AppColors.expense(ctx)),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final paise = MoneyHelpers.parseRupeesToPaise(amount.trim());
                if (paise == null || paise <= 0) return;
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    final amtPaise = MoneyHelpers.parseRupeesToPaise(amount.trim());
    if (!context.mounted || ok != true || amtPaise == null || amtPaise <= 0) {
      return;
    }

    final entry = FriendEntry(
      id: existing?.id ?? '',
      friendId: friendId,
      type: existing?.type ?? initialType,
      amountPaise: amtPaise,
      note: note.trim(),
      date: date,
    );
    final err = await ref
        .read(friendsControllerProvider.notifier)
        .saveEntry(entry);
    if (err != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err.message)));
    } else {
      await HapticFeedback.lightImpact();
    }
  }

  Future<void> _showSettleUpDialog(
    BuildContext context,
    WidgetRef ref,
    Friend friend,
    int netPaise,
    String symbol,
  ) async {
    if (netPaise == 0) return;
    var amount = MoneyHelpers.toInputString(netPaise.abs());
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Settle up'),
        content: TextFormField(
          initialValue: amount,
          onChanged: (value) => amount = value,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: netPaise > 0
                ? 'Amount they paid you'
                : 'Amount you paid them',
            helperText:
                'Max: ${MoneyHelpers.formatPaise(netPaise.abs(), symbol: symbol)}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Record'),
          ),
        ],
      ),
    );
    final rawPaise = MoneyHelpers.parseRupeesToPaise(amount.trim()) ?? 0;
    if (!context.mounted || ok != true) return;

    final validation = FriendCalculator.validateSettlement(
      currentNetPaise: netPaise,
      settlementAmountPaise: rawPaise,
    );
    if (!validation.isValid) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(validation.errorMessage ?? 'Invalid amount.')),
        );
      }
      return;
    }

    await ref
        .read(friendsControllerProvider.notifier)
        .addEntry(
          FriendEntry(
            id: '',
            friendId: friend.id,
            type: validation.entryType!,
            amountPaise: rawPaise,
            note: 'Settlement',
            date: DateTime.now(),
          ),
        );
    await HapticFeedback.lightImpact();
  }

  Future<void> _editFriend(
    BuildContext context,
    WidgetRef ref,
    Friend friend,
  ) async {
    var name = friend.name;
    var phone = friend.phone;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Edit friend'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: name,
              onChanged: (value) => name = value,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Name',
                counterText: '',
              ),
            ),
            const SizedBox(height: AppConstants.space8),
            TextFormField(
              initialValue: phone,
              onChanged: (value) => phone = value,
              maxLength: 40,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone (optional)',
                counterText: '',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!context.mounted || ok != true || name.trim().isEmpty) return;
    await ref
        .read(friendsControllerProvider.notifier)
        .updateFriend(friend.copyWith(name: name.trim(), phone: phone.trim()));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friends = ref.watch(friendsStreamProvider).asData?.value ?? const [];
    final friend = friends.where((f) => f.id == friendId).firstOrNull;
    if (friend == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Friend')),
        body: const Center(child: Text('Friend not found.')),
      );
    }

    final entries = ref.watch(friendEntriesByIdProvider)[friend.id] ?? const [];
    final runningRows = FriendCalculator.computeRunningBalances(entries)
        .reversed
        .toList();
    final netPaise = FriendCalculator.computeNetBalancePaise(entries);
    final symbol = ref.watch(currencySymbolProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(friend.name),
            if (friend.phone.isNotEmpty)
              Text(friend.phone, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Edit friend',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _editFriend(context, ref, friend),
          ),
          IconButton(
            tooltip: 'Delete friend',
            icon: Icon(
              Icons.delete_outline_rounded,
              color: AppColors.expense(context),
            ),
            onPressed: () async {
              final ok = await showConfirmDialog(
                context,
                title: 'Delete ${friend.name}?',
                message: 'Removes this friend and all ledger entries.',
                confirmLabel: 'Delete',
                destructive: true,
              );
              if (!ok) return;
              await ref
                  .read(friendsControllerProvider.notifier)
                  .deleteFriend(friend.id);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppConstants.space16),
            child: Column(
              children: [
                AppCard(
                  child: Column(
                    children: [
                      Text(
                        netPaise > 0
                            ? 'Owes you'
                            : netPaise < 0
                            ? 'You owe'
                            : 'Settled',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      AmountText(
                        paise: netPaise.abs(),
                        currencySymbol: symbol,
                        tone: netPaise > 0
                            ? AmountTone.income
                            : netPaise < 0
                            ? AmountTone.expense
                            : AmountTone.neutral,
                        style: Theme.of(context).textTheme.displaySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.space8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => SharePlus.instance.share(
                          ShareParams(
                            text: FriendCalculator.buildReminderMessage(
                              friendName: friend.name,
                              netBalancePaise: netPaise,
                              currencySymbol: symbol,
                            ),
                          ),
                        ),
                        child: const Text('Reminder'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            _exportStatement(context, friend, entries),
                        child: const Text('Statement'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: netPaise == 0
                            ? null
                            : () => _showSettleUpDialog(
                                context,
                                ref,
                                friend,
                                netPaise,
                                symbol,
                              ),
                        child: const Text('Settle up'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppColors.raised(context),
            child: const Row(
              children: [
                Expanded(
                  child: Text(
                    'ENTRY',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(
                  width: 84,
                  child: Text(
                    'YOU GAVE',
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(
                  width: 84,
                  child: Text(
                    'YOU GOT',
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: runningRows.isEmpty
                ? const Center(child: Text('No entries yet.'))
                : ListView.builder(
                    itemCount: runningRows.length,
                    itemBuilder: (_, i) {
                      final r = runningRows[i];
                      final isPositive = r.deltaPaise > 0;
                      return InkWell(
                        onTap: () => _showEntryDialog(
                          context,
                          ref,
                          friendId: friend.id,
                          initialType: r.entry.type,
                          existing: r.entry,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: AppColors.divider(context),
                                width: 0.7,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      DateHelpers.formatMonthDay(r.entry.date),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(
                                      r.entry.note.isNotEmpty
                                          ? r.entry.note
                                          : r.entry.type.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                    Text(
                                      'Bal: ${MoneyHelpers.formatPaise(r.runningBalancePaise, symbol: symbol)}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: 84,
                                child: isPositive
                                    ? Align(
                                        alignment: Alignment.centerRight,
                                        child: AmountText(
                                          paise: r.entry.amountPaise,
                                          currencySymbol: symbol,
                                          tone: AmountTone.income,
                                          showSign: true,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                              SizedBox(
                                width: 84,
                                child: !isPositive
                                    ? Align(
                                        alignment: Alignment.centerRight,
                                        child: AmountText(
                                          paise: r.entry.amountPaise,
                                          currencySymbol: symbol,
                                          tone: AmountTone.expense,
                                          showSign: true,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.space12),
          child: Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.income(context),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _showEntryDialog(
                    context,
                    ref,
                    friendId: friend.id,
                    initialType: FriendEntryType.gave,
                  ),
                  child: const Text('I gave'),
                ),
              ),
              const SizedBox(width: AppConstants.space12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.expense(context),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _showEntryDialog(
                    context,
                    ref,
                    friendId: friend.id,
                    initialType: FriendEntryType.took,
                  ),
                  child: const Text('I took'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
