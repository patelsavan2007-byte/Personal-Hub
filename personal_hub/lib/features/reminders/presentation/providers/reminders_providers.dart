import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/core/services/sound_service.dart';
import 'package:personal_hub/features/reminders/data/models/reminder.dart';
import 'package:personal_hub/features/reminders/data/reminder_scheduler_service.dart';
import 'package:personal_hub/features/reminders/data/reminders_repository.dart';
import 'package:personal_hub/features/reminders/domain/reminder_scheduler_math.dart';

final soundServiceProvider = Provider<SoundService>((ref) => SoundService());

final reminderSchedulerProvider = Provider<ReminderSchedulerService>(
  (ref) =>
      ReminderSchedulerService(soundService: ref.watch(soundServiceProvider)),
);

final remindersRepositoryProvider = Provider<RemindersRepository>(
  (ref) => FirestoreRemindersRepository(ref.watch(firestoreProvider)),
);

final remindersStreamProvider = StreamProvider<List<Reminder>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(remindersRepositoryProvider).watchReminders(uid);
});

/// Keeps the device's local notifications and alarms synced with Firestore.
/// Also disables expired one-time reminders so Firestore reflects reality.
final reminderSyncEffectProvider = Provider<void>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return;

  final remindersAsync = ref.watch(remindersStreamProvider);
  final reminders = remindersAsync.asData?.value;
  if (reminders == null) return;

  final scheduler = ref.read(reminderSchedulerProvider);
  final repo = ref.read(remindersRepositoryProvider);
  final now = DateTime.now();

  unawaited(() async {
    try {
      await scheduler.syncFromFirestore(reminders);
    } catch (_) {
      // Ignore scheduling errors in tests or restricted environments.
    }

    for (final r in reminders) {
      if (r.enabled &&
          r.repeat == ReminderRepeat.none &&
          r.dateTime.isBefore(now.subtract(const Duration(seconds: 5)))) {
        await repo.setEnabled(uid, r.id, false);
      }
    }
  }());
});

/// Keep the computed occurrence so recurring reminders show their next date.
final nextReminderProvider =
    Provider.autoDispose<({Reminder reminder, DateTime next})?>((ref) {
      final reminders =
          ref.watch(remindersStreamProvider).asData?.value ?? const [];
      final now = DateTime.now();
      ({Reminder reminder, DateTime next})? closest;
      for (final reminder in reminders) {
        final next = ReminderSchedulerMath.nextOccurrence(reminder, now);
        if (next != null && (closest == null || next.isBefore(closest.next))) {
          closest = (reminder: reminder, next: next);
        }
      }
      if (closest != null) {
        final timer = Timer(
          closest.next.difference(now) + const Duration(seconds: 1),
          ref.invalidateSelf,
        );
        ref.onDispose(timer.cancel);
      }
      return closest;
    });

class RemindersController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<AppFailure?> saveReminder(Reminder reminder) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return const AppFailure(message: 'Please sign in first.');
    state = const AsyncLoading();
    try {
      await ref.read(reminderSchedulerProvider).requestPermissions();
      await ref.read(remindersRepositoryProvider).saveReminder(uid, reminder);
      state = const AsyncData(null);
      return null;
    } catch (e) {
      final failure = FailureMapper.fromException(e);
      state = AsyncError(failure, StackTrace.current);
      return failure;
    }
  }

  Future<void> toggleEnabled(Reminder reminder, bool enabled) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    if (enabled) {
      await ref.read(reminderSchedulerProvider).requestPermissions();
    }
    await ref
        .read(remindersRepositoryProvider)
        .setEnabled(uid, reminder.id, enabled);
  }

  Future<void> deleteReminder(String reminderId) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref.read(remindersRepositoryProvider).deleteReminder(uid, reminderId);
  }

  Future<void> restoreReminder(Reminder reminder) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref.read(remindersRepositoryProvider).restoreReminder(uid, reminder);
  }
}

final remindersControllerProvider =
    AsyncNotifierProvider<RemindersController, void>(RemindersController.new);
