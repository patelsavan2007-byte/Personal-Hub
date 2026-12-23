import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_theme.dart';
import 'package:personal_hub/core/theme/theme_provider.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:personal_hub/features/reminders/presentation/screens/alarm_ring_screen.dart';
import 'package:personal_hub/router.dart';

/// Root Material 3 widget wired to V2 theme, GoRouter, migration, and reminders.
class PersonalHubApp extends ConsumerStatefulWidget {
  const PersonalHubApp({super.key});

  @override
  ConsumerState<PersonalHubApp> createState() => _PersonalHubAppState();
}

class _PersonalHubAppState extends ConsumerState<PersonalHubApp> {
  StreamSubscription<AlarmSettings>? _ringSub;

  @override
  void initState() {
    super.initState();
    _ringSub = ref.read(reminderSchedulerProvider).ringStream.listen((settings) {
      final nav = appRootNavigatorKey.currentState;
      if (nav == null) return;
      nav.push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => AlarmRingScreen(alarmSettings: settings),
        ),
      );
    });
  }

  @override
  void dispose() {
    _ringSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);
    ref.watch(schemaMigrationEffectProvider);
    ref.watch(reminderSyncEffectProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
