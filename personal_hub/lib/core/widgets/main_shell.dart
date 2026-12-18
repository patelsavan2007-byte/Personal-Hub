import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/features/friends/presentation/screens/friends_tab_view.dart';
import 'package:personal_hub/features/habits/presentation/screens/habit_form_screen.dart';
import 'package:personal_hub/features/money/presentation/screens/money_screen.dart';
import 'package:personal_hub/features/money/presentation/screens/transaction_form_screen.dart';
import 'package:personal_hub/features/notes/presentation/screens/note_editor_screen.dart';
import 'package:personal_hub/features/reminders/presentation/screens/reminder_form_screen.dart';

/// Bottom navigation shell holding the 5 main tabs and a contextual FAB
/// that opens each tab's real create form/dialog.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    _TabMeta(label: 'Home', icon: Icons.home_outlined, activeIcon: Icons.home_rounded),
    _TabMeta(
      label: 'Habits',
      icon: Icons.check_circle_outline_rounded,
      activeIcon: Icons.check_circle_rounded,
      fabTooltip: 'Add habit',
    ),
    _TabMeta(
      label: 'Money',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
      fabTooltip: 'Add',
    ),
    _TabMeta(
      label: 'Notes',
      icon: Icons.sticky_note_2_outlined,
      activeIcon: Icons.sticky_note_2_rounded,
      fabTooltip: 'New note',
    ),
    _TabMeta(
      label: 'Reminders',
      icon: Icons.notifications_none_rounded,
      activeIcon: Icons.notifications_rounded,
      fabTooltip: 'Add reminder',
    ),
  ];

  void _onFabPressed(BuildContext context, WidgetRef ref, int index) {
    switch (index) {
      case 1:
        openHabitForm(context);
      case 2:
        final segment = ref.read(moneySegmentProvider);
        if (segment == MoneySegment.friends) {
          openAddFriendDialog(context, ref);
        } else {
          openTransactionForm(context);
        }
      case 3:
        openNoteEditor(context);
      case 4:
        openReminderForm(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = navigationShell.currentIndex;
    String? fabTooltip = _tabs[currentIndex].fabTooltip;
    if (currentIndex == 2) {
      final segment = ref.watch(moneySegmentProvider);
      fabTooltip =
          segment == MoneySegment.friends ? 'Add friend' : 'Add transaction';
    }

    return Scaffold(
      body: navigationShell,
      floatingActionButton: fabTooltip == null
          ? null
          : FloatingActionButton(
              onPressed: () => _onFabPressed(context, ref, currentIndex),
              tooltip: fabTooltip,
              child: const Icon(Icons.add_rounded),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == currentIndex,
          );
        },
        destinations: _tabs
            .map(
              (tab) => NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.activeIcon),
                label: tab.label,
              ),
            )
            .toList(),
      ),
    );
  }
}

class _TabMeta {
  const _TabMeta({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.fabTooltip,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String? fabTooltip;
}
