import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/formatters.dart';
import 'package:personal_hub/core/widgets/add_button.dart';
import 'package:personal_hub/core/widgets/amount_text.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';
import 'package:personal_hub/core/widgets/error_view.dart';
import 'package:personal_hub/core/widgets/loading_view.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/core/widgets/segmented_tabs.dart';
import 'package:personal_hub/core/widgets/summary_row.dart';
import 'package:personal_hub/features/friends/data/models/friend_models.dart';


import 'package:personal_hub/features/friends/presentation/providers/friends_providers.dart';
import 'package:personal_hub/features/friends/presentation/screens/friend_detail_screen.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

import 'split_bill.dart';

enum _FriendFilter { all, toGet, toGive, settled }

enum _FriendSort { amount, recent, name }

/// Friends ledger parties list screen matching Design System V2.
class FriendsTabView extends ConsumerStatefulWidget {
  const FriendsTabView({super.key, this.embedded = false});
  final bool embedded;

  @override
  ConsumerState<FriendsTabView> createState() => _FriendsTabViewState();
}

class _FriendsTabViewState extends ConsumerState<FriendsTabView> {
  final _searchCtrl = TextEditingController();
  _FriendFilter _filter = _FriendFilter.all;
  _FriendSort _sort = _FriendSort.amount;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showAddFriendDialog() async {
    var name = '';
    var phone = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Add friend'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: name,
              onChanged: (value) => name = value,
              autofocus: true,
              maxLength: 120,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Name',
                counterText: '',
              ),
            ),
            const SizedBox(height: AppConstants.space12),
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
            onPressed: () {
              if (name.trim().isEmpty) return;
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (!mounted || ok != true || name.trim().isEmpty) return;
    final err = await ref
        .read(friendsControllerProvider.notifier)
        .addFriend(name.trim(), phone: phone.trim());
    if (err != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final friendsAsync = ref.watch(friendsStreamProvider);
    final netById = ref.watch(friendNetBalancesProvider);
    final totals = ref.watch(friendsTotalsProvider);
    final symbol = ref.watch(currencySymbolProvider);
    final isOffline = ref.watch(isOfflineOrPendingProvider);
    final query = _searchCtrl.text.trim().toLowerCase();

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Text('Friends'),
              actions: [
                if (isOffline)
                  const Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: Center(child: OfflineChip()),
                  ),
              ],
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SummaryRow(
              currencySymbol: symbol,
              items: [
                SummaryItem(
                  label: 'To collect',
                  paise: totals.youWillGetPaise,
                  tone: AmountTone.income,
                ),
                SummaryItem(
                  label: 'To pay',
                  paise: totals.youWillGivePaise,
                  tone: AmountTone.expense,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Search friends',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      isDense: true,
                      suffixIcon: query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                if (friendsAsync.asData?.value.isNotEmpty == true)
                  TextButton(
                    onPressed: () =>
                        splitBill(context, ref, friendsAsync.requireValue),
                    child: const Text('Split bill'),
                  ),
                PopupMenuButton<_FriendSort>(
                  tooltip: 'Sort',
                  icon: const Icon(Icons.sort_rounded),
                  onSelected: (v) => setState(() => _sort = v),
                  itemBuilder: (_) => [
                    CheckedPopupMenuItem(
                      value: _FriendSort.amount,
                      checked: _sort == _FriendSort.amount,
                      child: const Text('Largest balance'),
                    ),
                    CheckedPopupMenuItem(
                      value: _FriendSort.recent,
                      checked: _sort == _FriendSort.recent,
                      child: const Text('Most recent'),
                    ),
                    CheckedPopupMenuItem(
                      value: _FriendSort.name,
                      checked: _sort == _FriendSort.name,
                      child: const Text('Name'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SegmentedTabs<_FriendFilter>(
              options: const [
                (value: _FriendFilter.all, label: 'All'),
                (value: _FriendFilter.toGet, label: 'Collect'),
                (value: _FriendFilter.toGive, label: 'Pay'),
                (value: _FriendFilter.settled, label: 'Settled'),
              ],
              selected: _filter,
              onChanged: (v) => setState(() => _filter = v),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: friendsAsync.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(
                message: FailureMapper.fromException(e).message,
                onRetry: () => ref.invalidate(friendsStreamProvider),
              ),
              data: (all) {
                final list = all.where((f) {
                  final net = netById[f.id] ?? 0;
                  switch (_filter) {
                    case _FriendFilter.all:
                      break;
                    case _FriendFilter.toGet:
                      if (net <= 0) return false;
                    case _FriendFilter.toGive:
                      if (net >= 0) return false;
                    case _FriendFilter.settled:
                      if (net != 0) return false;
                  }
                  if (query.isNotEmpty &&
                      !f.name.toLowerCase().contains(query) &&
                      !f.phone.toLowerCase().contains(query)) {
                    return false;
                  }
                  return true;
                }).toList();

                if (list.isEmpty) {
                  return EmptyState(
                    icon: Icons.people_outline_rounded,
                    message: all.isEmpty
                        ? 'No friends added yet.'
                        : 'No friends match this filter.',
                    actionLabel: all.isEmpty ? 'Add friend' : null,
                    onAction: all.isEmpty ? _showAddFriendDialog : null,
                  );
                }

                list.sort((a, b) {
                  switch (_sort) {
                    case _FriendSort.amount:
                      return (netById[b.id] ?? 0).abs().compareTo(
                        (netById[a.id] ?? 0).abs(),
                      );
                    case _FriendSort.recent:
                      final ta =
                          a.lastActivityAt ??
                          DateTime.fromMillisecondsSinceEpoch(0);
                      final tb =
                          b.lastActivityAt ??
                          DateTime.fromMillisecondsSinceEpoch(0);
                      return tb.compareTo(ta);
                    case _FriendSort.name:
                      return a.name.toLowerCase().compareTo(
                        b.name.toLowerCase(),
                      );
                  }
                });

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final f = list[i];
                    final net = netById[f.id] ?? 0;
                    return _FriendRow(
                      friend: f,
                      netPaise: net,
                      symbol: symbol,
                      colorIndex: i,
                      onTap: () => openFriendDetail(context, f),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: AddButton(
        label: 'Add friend',
        onPressed: _showAddFriendDialog,
      ),
    );
  }
}

class _FriendRow extends StatelessWidget {
  const _FriendRow({
    required this.friend,
    required this.netPaise,
    required this.symbol,
    required this.colorIndex,
    required this.onTap,
  });

  final Friend friend;
  final int netPaise;
  final String symbol;
  final int colorIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeColor =
        AppColors.itemPalette[colorIndex % AppColors.itemPalette.length];
    final tone = netPaise > 0
        ? AmountTone.income
        : netPaise < 0
        ? AmountTone.expense
        : AmountTone.neutral;
    final statusLabel = netPaise > 0
        ? 'owes you'
        : netPaise < 0
        ? 'you owe'
        : 'settled';

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.divider(context), width: 0.7),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: badgeColor.withValues(alpha: 0.2),
              child: Text(
                AppFormatters.initials(friend.name),
                style: TextStyle(
                  color: badgeColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: AppConstants.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    friend.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    DateHelpers.formatRelativeDay(friend.lastActivityAt),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                AmountText(
                  paise: netPaise.abs(),
                  currencySymbol: symbol,
                  tone: tone,
                  showSign: false,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  statusLabel,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: netPaise > 0
                        ? AppColors.income(context)
                        : netPaise < 0
                        ? AppColors.expense(context)
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
