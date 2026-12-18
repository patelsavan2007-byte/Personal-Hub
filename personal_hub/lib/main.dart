import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/app.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/reminders/data/reminder_scheduler_service.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:personal_hub/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase with generated Android options.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Enable offline disk cache so reads and writes work without internet.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // Initialize timezone + local notifications + alarm engine before UI starts.
  final scheduler = ReminderSchedulerService();
  await scheduler.ensureInitialized();

  runApp(
    ProviderScope(
      overrides: [
        reminderSchedulerProvider.overrideWithValue(scheduler),
        reminderCleanupServiceProvider.overrideWithValue(scheduler),
      ],
      child: const PersonalHubApp(),
    ),
  );
}
