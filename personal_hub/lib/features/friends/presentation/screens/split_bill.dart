import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/friends/data/models/friend_models.dart';
import 'package:personal_hub/features/friends/domain/friend_calculator.dart';
import 'package:personal_hub/features/friends/presentation/providers/friends_providers.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

Future<void> splitBill(
  BuildContext context,
  WidgetRef ref,
  List<Friend> friends,
) async {
  final uid = ref.read(currentUserIdProvider);
  if (uid == null) return;
  final symbol = ref.read(currencySymbolProvider);
  final selected = <String>{};
  int total = 0;
  var note = '';
  String amount(int value) => MoneyHelpers.formatPaise(value, symbol: symbol);
  final entries = await showDialog<List<FriendEntry>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) {
        final shares = selected.isNotEmpty && total > selected.length
            ? FriendCalculator.splitBill(total, selected.length)
            : null;
        return AlertDialog(
          title: const Text('Split a bill I paid'),
          scrollable: true,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: 'Bill total ($symbol)'),
                onChanged: (value) => update(
                  () => total =
                      MoneyHelpers.parseRupeesToPaise(value.trim()) ?? 0,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  counterText: '',
                ),
                onChanged: (v) => note = v.trim(),
              ),
              const SizedBox(height: 16),
              const Text('You are included. Who else shared the bill?'),
              for (final friend in friends)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(friend.name),
                  subtitle: friend.phone.isEmpty ? null : Text(friend.phone),
                  value: selected.contains(friend.id),
                  onChanged: (on) => update(() {
                    if (on == true) {
                      selected.add(friend.id);
                    } else {
                      selected.remove(friend.id);
                    }
                  }),
                ),
              if (shares != null) ...[
                const Divider(),
                Text('Your share  ${amount(shares.mine)}'),
                Text(
                  'Collect ${amount(shares.each)} from each friend',
                  style: Theme.of(ctx).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Only friend balances change. Record your own share in Money.',
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: shares == null
                  ? null
                  : () {
                      final now = DateTime.now();
                      Navigator.pop(ctx, [
                        for (final id in selected)
                          FriendEntry(
                            id: '',
                            friendId: id,
                            type: FriendEntryType.gave,
                            amountPaise: shares.each,
                            note: note.isEmpty ? 'Shared bill' : note,
                            date: now,
                          ),
                      ]);
                    },
              child: const Text('Add shares'),
            ),
          ],
        );
      },
    ),
  );
  if (entries == null ||
      !context.mounted ||
      uid != ref.read(currentUserIdProvider)) {
    return;
  }
  try {
    await ref.read(friendsRepositoryProvider).addEntries(uid, entries);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added ${amount(entries.first.amountPaise)} for each of ${entries.length} friends.',
        ),
      ),
    );
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not save the split. Please try again.'),
      ),
    );
  }
}
