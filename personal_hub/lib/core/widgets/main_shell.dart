import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Bottom navigation shell holding the 5 main tabs and a contextual FAB.
/// Uses GoRouter's [StatefulNavigationShell] so each tab keeps its own back stack.
class MainShell extends StatelessWidget {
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
      fabTooltip: 'Add transaction',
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

  void _onFabPressed(BuildContext context, int index) {
    final tooltip = _tabs[index].fabTooltip;
    if (tooltip == null) return;
    // In later phases each tab will open its real create sheet/screen.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$tooltip will open here in its feature phase.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;
    final fabTooltip = _tabs[currentIndex].fabTooltip;

    return Scaffold(
      body: navigationShell,
      floatingActionButton: fabTooltip == null
          ? null
          : FloatingActionButton(
              onPressed: () => _onFabPressed(context, currentIndex),
              tooltip: fabTooltip,
              child: const Icon(Icons.add_rounded),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) {
          // Tapping the current tab pops back to that tab's root route.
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
