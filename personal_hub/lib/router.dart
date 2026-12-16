import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_hub/core/widgets/main_shell.dart';
import 'package:personal_hub/features/habits/presentation/screens/habits_screen.dart';
import 'package:personal_hub/features/home/presentation/screens/home_screen.dart';
import 'package:personal_hub/features/money/presentation/screens/money_screen.dart';
import 'package:personal_hub/features/notes/presentation/screens/notes_screen.dart';
import 'package:personal_hub/features/reminders/presentation/screens/reminders_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// App router using [StatefulShellRoute.indexedStack] so every bottom tab
/// keeps its own navigation stack and scroll state.
final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/home',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/habits',
              builder: (context, state) => const HabitsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/money',
              builder: (context, state) => const MoneyScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/notes',
              builder: (context, state) => const NotesScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/reminders',
              builder: (context, state) => const RemindersScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
