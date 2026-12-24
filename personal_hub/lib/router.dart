import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_routes.dart';
import 'package:personal_hub/core/widgets/main_shell.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/auth/presentation/screens/login_screen.dart';
import 'package:personal_hub/features/auth/presentation/screens/splash_screen.dart';
import 'package:personal_hub/features/friends/presentation/screens/friends_tab_view.dart';
import 'package:personal_hub/features/habits/presentation/screens/habits_screen.dart';
import 'package:personal_hub/features/home/presentation/screens/home_screen.dart';
import 'package:personal_hub/features/import_export/presentation/screens/import_export_screen.dart';
import 'package:personal_hub/features/money/presentation/screens/money_screen.dart';
import 'package:personal_hub/features/more/presentation/screens/about_screen.dart';
import 'package:personal_hub/features/more/presentation/screens/more_screen.dart';
import 'package:personal_hub/features/more/presentation/screens/privacy_policy_screen.dart';
import 'package:personal_hub/features/more/presentation/screens/terms_screen.dart';
import 'package:personal_hub/features/notes/presentation/screens/notes_screen.dart';
import 'package:personal_hub/features/reminders/presentation/screens/fix_reminders_screen.dart';
import 'package:personal_hub/features/reminders/presentation/screens/reminders_screen.dart';
import 'package:personal_hub/features/settings/presentation/screens/settings_screen.dart';

/// Root navigator key shared with global alarm screen listener.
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
    return location == AppRoutes.splash ? null : AppRoutes.splash;
  }
  if (!isAuthenticated) {
    return location == AppRoutes.login ? null : AppRoutes.login;
  }
  if (location == AppRoutes.splash || location == AppRoutes.login) {
    return AppRoutes.home;
  }
  return null;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    navigatorKey: appRootNavigatorKey,
    initialLocation: AppRoutes.splash,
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
        path: AppRoutes.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.friends,
        parentNavigatorKey: appRootNavigatorKey,
        builder: (_, _) => const FriendsTabView(),
      ),
      GoRoute(
        path: AppRoutes.more,
        parentNavigatorKey: appRootNavigatorKey,
        builder: (_, _) => const MoreScreen(),
      ),
      GoRoute(
        path: AppRoutes.fixReminders,
        parentNavigatorKey: appRootNavigatorKey,
        builder: (_, _) => const FixRemindersScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        parentNavigatorKey: appRootNavigatorKey,
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.importExport,
        parentNavigatorKey: appRootNavigatorKey,
        builder: (_, _) => const ImportExportScreen(),
      ),
      GoRoute(
        path: AppRoutes.privacy,
        parentNavigatorKey: appRootNavigatorKey,
        builder: (_, _) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: AppRoutes.terms,
        parentNavigatorKey: appRootNavigatorKey,
        builder: (_, _) => const TermsScreen(),
      ),
      GoRoute(
        path: AppRoutes.about,
        parentNavigatorKey: appRootNavigatorKey,
        builder: (_, _) => const AboutScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: AppRoutes.home, builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: AppRoutes.habits, builder: (_, _) => const HabitsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: AppRoutes.money, builder: (_, _) => const MoneyScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: AppRoutes.notes, builder: (_, _) => const NotesScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: AppRoutes.reminders, builder: (_, _) => const RemindersScreen()),
            ],
          ),
        ],
      ),
    ],
  );
});
