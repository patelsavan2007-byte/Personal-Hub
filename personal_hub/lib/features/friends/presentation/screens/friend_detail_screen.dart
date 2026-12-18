import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/formatters.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/big_amount_text.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';
import 'package:personal_hub/features/friends/data/models/friend_models.dart';
import 'package:personal_hub/features/friends/domain/friend_calculator.dart';
import 'package:personal_hub/features/friends/presentation/providers/friends_providers.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the detail ledger screen for one friend.
Future<void> openFriendDetail(BuildContext context, Friend friend) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => FriendDetailScreen(friend: friend),
    ),
  );
}

class FriendDetailScreen extends ConsumerWidget {
  const FriendDetailScreen({super.key, required this.friend});

  final Friend friend;

  Future<void> _showEntrySheet(
    BuildContext context,
    WidgetRef ref, {
    required FriendEntryType type,
    required int currentNetPaise,
    required String symbol,
  }) async {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final isSettlement =
        type == FriendEntryType.received || type == FriendEntryType.paid;

    if (isSettlement && currentNetPaise != 0) {
      final abs = currentNetPaise.abs();
      final r = abs ~/ 100;
      final p = abs % 100;
      amountCtrl.text = p == 0 ? '$r' : '$r.${p.toString().padLeft(2, '0')}';
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppConstants.space16,
          AppConstants.space24,
          AppConstants.space16,
          MediaQuery.of(ctx).viewInsets.bottom + AppConstants.space24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isSettlement ? 'Settle up' : type.label,
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: AppConstants.space16),
            TextField(
              controller: amountCtrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: '$symbol ',
              ),
            ),
            const SizedBox(height: AppConstants.space12),
            TextField(
              controller: noteCtrl,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
              ),
            ),
            const SizedBox(height: AppConstants.space16),
            FilledButton(
              onPressed: () async {
                final paise = MoneyHelpers.parseRupeesToPaise(amountCtrl.text);
                if (paise == null || paise <= 0) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Enter a valid amount greater than 0.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  return;
                }

                var finalType = type;
                if (isSettlement) {
                  final check = FriendCalculator.validateSettlement(
                    currentNetPaise: currentNetPaise,
                    settlementAmountPaise: paise,
                  );
                  if (!check.isValid) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                        content: Text(check.errorMessage ?? 'Invalid settlement.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    return;
                  }
                  finalType = check.entryType!;
                }

                final failure =
                    await ref.read(friendsControllerProvider.notifier).addEntry(
                          FriendEntry(
                            id: '',
                            friendId: friend.id,
                            type: finalType,
                            amountPaise: paise,
                            note: noteCtrl.text.trim(),
                            date: DateTime.now(),
                          ),
                        );
                if (!ctx.mounted) return;
                if (failure != null) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text(failure.message),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  return;
                }
                await HapticFeedback.lightImpact();
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(isSettlement ? 'Record settlement' : 'Save entry'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${friend.name}?'),
        content: const Text(
          'This removes the friend and all ledger entries with them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(friendsControllerProvider.notifier).deleteFriend(friend.id);
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final entries = (ref.watch(friendEntriesStreamProvider).asData?.value ?? const [])
        .where((e) => e.friendId == friend.id)
        .toList();
    final netPaise = FriendCalculator.computeNetBalancePaise(entries);
    final currencyCode =
        ref.watch(userProfileProvider).asData?.value?.settings.currency ?? 'INR';
    final symbol = AppConstants.symbolForCurrency(currencyCode);

    final statusLabel = netPaise > 0
        ? 'owes you'
        : netPaise < 0
            ? 'you owe'
            : 'Settled';
    final tone = netPaise > 0
        ? AmountTone.income
        : netPaise < 0
            ? AmountTone.expense
            : AmountTone.neutral;

    return Scaffold(
      appBar: AppBar(
        title: Text(friend.name),
        actions: [
          IconButton(
            tooltip: 'Share reminder',
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              final msg = FriendCalculator.buildReminderMessage(
                friendName: friend.name,
                netBalancePaise: netPaise,
                currencySymbol: symbol,
              );
              SharePlus.instance.share(ShareParams(text: msg));
            },
          ),
          IconButton(
            tooltip: 'Delete friend',
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expenseRed),
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppConstants.space16),
            child: AppCard(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.friendsTint.withValues(alpha: 0.14),
                    child: Text(
                      AppFormatters.initials(friend.name),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppColors.friendsTint,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppConstants.space12),
                  BigAmountText(
                    paise: netPaise.abs(),
                    currencySymbol: symbol,
                    tone: tone,
                  ),
                  Text(statusLabel, style: theme.textTheme.bodySmall),
                  const SizedBox(height: AppConstants.space16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.incomeGreen,
                          ),
                          onPressed: () => _showEntrySheet(
                            context,
                            ref,
                            type: FriendEntryType.gave,
                            currentNetPaise: netPaise,
                            symbol: symbol,
                          ),
                          child: const Text('I gave'),
                        ),
                      ),
                      const SizedBox(width: AppConstants.space12),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.expenseRed,
                          ),
                          onPressed: () => _showEntrySheet(
                            context,
                            ref,
                            type: FriendEntryType.took,
                            currentNetPaise: netPaise,
                            symbol: symbol,
                          ),
                          child: const Text('I took'),
                        ),
                      ),
                    ],
                  ),
                  if (netPaise != 0) ...[
                    const SizedBox(height: AppConstants.space8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _showEntrySheet(
                          context,
                          ref,
                          type: netPaise > 0
                              ? FriendEntryType.received
                              : FriendEntryType.paid,
                          currentNetPaise: netPaise,
                          symbol: symbol,
                        ),
                        icon: const Icon(Icons.handshake_rounded),
                        label: const Text('Settle up'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: entries.isEmpty
                ? const EmptyState(
                    icon: Icons.swap_horiz_rounded,
                    accentColor: AppColors.friendsTint,
                    message: 'No entries yet. Tap "I gave" or "I took".',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.space16,
                      0,
                      AppConstants.space16,
                      AppConstants.space24,
                    ),
                    itemCount: entries.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppConstants.space8),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      final isPositive = entry.type == FriendEntryType.gave ||
                          entry.type == FriendEntryType.paid;
                      return Dismissible(
                        key: ValueKey(entry.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding:
                              const EdgeInsets.only(right: AppConstants.space16),
                          decoration: BoxDecoration(
                            color: AppColors.expenseRed,
                            borderRadius:
                                BorderRadius.circular(AppConstants.cardRadius),
                          ),
                          child: const Icon(Icons.delete_rounded, color: Colors.white),
                        ),
                        onDismissed: (_) => ref
                            .read(friendsControllerProvider.notifier)
                            .deleteEntry(entry.id),
                        child: AppCard(
                          padding: const EdgeInsets.all(AppConstants.space12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.type.label,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    if (entry.note.isNotEmpty)
                                      Text(
                                        entry.note,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    Text(
                                      DateHelpers.formatShortDate(entry.date),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              BigAmountText(
                                paise: entry.amountPaise,
                                currencySymbol: symbol,
                                tone: isPositive
                                    ? AmountTone.income
                                    : AmountTone.expense,
                                showSign: true,
                                style: theme.textTheme.titleMedium,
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
    );
  }
}
