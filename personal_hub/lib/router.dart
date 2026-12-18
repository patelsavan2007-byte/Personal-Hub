import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/widgets/main_shell.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/auth/presentation/screens/login_screen.dart';
import 'package:personal_hub/features/auth/presentation/screens/splash_screen.dart';
import 'package:personal_hub/features/habits/presentation/screens/habits_screen.dart';
import 'package:personal_hub/features/home/presentation/screens/home_screen.dart';
import 'package:personal_hub/features/money/presentation/screens/money_screen.dart';
import 'package:personal_hub/features/notes/presentation/screens/notes_screen.dart';
import 'package:personal_hub/features/reminders/presentation/screens/fix_reminders_screen.dart';
import 'package:personal_hub/features/reminders/presentation/screens/reminders_screen.dart';
import 'package:personal_hub/features/settings/presentation/screens/settings_screen.dart';

/// Root navigator key shared with global alarm ringing listener.
final GlobalKey<NavigatorState> appRootNavigatorKey = GlobalKey<NavigatorState>();

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(authStateProvider, (_, _) => notifyListeners());
  }
}

/// Pure redirect function: Splash (loading) -> Login (signed out) -> Home (signed in).
String? computeAuthRedirect({
  required String location,
  required bool isAuthLoading,
  required bool isAuthenticated,
}) {
  if (isAuthLoading) {
    return location == '/splash' ? null : '/splash';
  }
  if (!isAuthenticated) {
    return location == '/login' ? null : '/login';
  }
  if (location == '/splash' || location == '/login') {
    return '/home';
  }
  return null;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    navigatorKey: appRootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authAsync = ref.read(authStateProvider);
      return computeAuthRedirect(
        location: state.matchedLocation,
        isAuthLoading: authAsync.isLoading && !authAsync.hasValue,
        isAuthenticated: authAsync.asData?.value != null,
      );
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: appRootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/fix-reminders',
        parentNavigatorKey: appRootNavigatorKey,
        builder: (context, state) => const FixRemindersScreen(),
      ),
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
});
