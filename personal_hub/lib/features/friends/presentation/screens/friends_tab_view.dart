import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/formatters.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/big_amount_text.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';
import 'package:personal_hub/core/widgets/error_view.dart';
import 'package:personal_hub/core/widgets/loading_view.dart';
import 'package:personal_hub/features/friends/presentation/providers/friends_providers.dart';
import 'package:personal_hub/features/friends/presentation/screens/friend_detail_screen.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

/// Dialog to add a new friend (shared by Friends tab FAB & EmptyState).
Future<void> openAddFriendDialog(BuildContext context, WidgetRef ref) async {
  final controller = TextEditingController();
  final added = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Add friend'),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: 120,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Name',
          hintText: 'e.g. Rahul',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (controller.text.trim().isEmpty) return;
            Navigator.of(ctx).pop(true);
          },
          child: const Text('Add'),
        ),
      ],
    ),
  );
  if (added != true) return;
  final name = controller.text.trim();
  if (name.isEmpty) return;
  await ref.read(friendsControllerProvider.notifier).addFriend(name);
  await HapticFeedback.lightImpact();
}

/// Friends Ledger sub-tab rendered inside the Money screen.
class FriendsTabView extends ConsumerWidget {
  const FriendsTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final friendsAsync = ref.watch(friendsStreamProvider);
    final netByFriend = ref.watch(friendNetBalancesProvider);
    final totals = ref.watch(friendsTotalsProvider);
    final currencyCode =
        ref.watch(userProfileProvider).asData?.value?.settings.currency ?? 'INR';
    final symbol = AppConstants.symbolForCurrency(currencyCode);

    return friendsAsync.when(
      loading: () => const LoadingView(),
      error: (err, _) => ErrorView(
        message: FailureMapper.fromException(err).message,
        onRetry: () => ref.invalidate(friendsStreamProvider),
      ),
      data: (friends) {
        if (friends.isEmpty) {
          return EmptyState(
            icon: Icons.people_outline_rounded,
            accentColor: AppColors.friendsTint,
            message: 'No friends yet. Add a friend to track who owes whom.',
            actionLabel: 'Add friend',
            onAction: () => openAddFriendDialog(context, ref),
          );
        }

        final sorted = [...friends]..sort((a, b) {
            final netA = (netByFriend[a.id] ?? 0).abs();
            final netB = (netByFriend[b.id] ?? 0).abs();
            return netB.compareTo(netA);
          });

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.space16,
            AppConstants.space8,
            AppConstants.space16,
            96,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('You will get', style: theme.textTheme.bodySmall),
                        const SizedBox(height: 4),
                        BigAmountText(
                          paise: totals.youWillGetPaise,
                          currencySymbol: symbol,
                          tone: AmountTone.income,
                          style: theme.textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppConstants.space12),
                Expanded(
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('You will give', style: theme.textTheme.bodySmall),
                        const SizedBox(height: 4),
                        BigAmountText(
                          paise: totals.youWillGivePaise,
                          currencySymbol: symbol,
                          tone: AmountTone.expense,
                          style: theme.textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.space16),
            ...sorted.map((friend) {
              final net = netByFriend[friend.id] ?? 0;
              final label = net > 0
                  ? 'owes you'
                  : net < 0
                      ? 'you owe'
                      : 'settled';
              final tone = net > 0
                  ? AmountTone.income
                  : net < 0
                      ? AmountTone.expense
                      : AmountTone.neutral;

              return Padding(
                padding: const EdgeInsets.only(bottom: AppConstants.space8),
                child: AppCard(
                  onTap: () => openFriendDetail(context, friend),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor:
                            AppColors.friendsTint.withValues(alpha: 0.14),
                        child: Text(
                          AppFormatters.initials(friend.name),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: AppColors.friendsTint,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppConstants.space12),
                      Expanded(
                        child: Text(friend.name, style: theme.textTheme.titleMedium),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          BigAmountText(
                            paise: net.abs(),
                            currencySymbol: symbol,
                            tone: tone,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(label, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
