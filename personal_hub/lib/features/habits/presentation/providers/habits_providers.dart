import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/habits/data/habits_repository.dart';
import 'package:personal_hub/features/habits/data/loop_habits_importer.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';
import 'package:personal_hub/features/habits/domain/habit_stats.dart';

final habitsRepositoryProvider = Provider<HabitsRepository>(
  (ref) => FirestoreHabitsRepository(ref.watch(firestoreProvider)),
);

final loopHabitsImporterProvider = Provider<LoopHabitsImporter>(
  (ref) => LoopHabitsImporter(ref.watch(firestoreProvider)),
);

final loopHabitsAutoImportProvider = FutureProvider<LoopImportResult?>((ref) async {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return null;
  if (user.email?.toLowerCase() != LoopHabitsImporter.targetOwnerEmail) {
    return null;
  }
  return ref.read(loopHabitsImporterProvider).importForUser(uid: user.uid);
});

final habitsStreamProvider = StreamProvider<List<Habit>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(habitsRepositoryProvider).watchHabits(uid);
});

final habitLogsStreamProvider = StreamProvider<List<HabitLog>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(habitsRepositoryProvider).watchLogs(uid);
});

/// Maps habitId -> (dateKey -> HabitLog) for fast table cell & chart lookups.
final logsByHabitProvider = Provider<Map<String, Map<String, HabitLog>>>((ref) {
  final logs = ref.watch(habitLogsStreamProvider).asData?.value ?? const [];
  final map = <String, Map<String, HabitLog>>{};
  for (final log in logs) {
    map.putIfAbsent(log.habitId, () => <String, HabitLog>{})[log.dateKey] = log;
  }
  return map;
});

final todayHabitsSummaryProvider = Provider<({int done, int total})>((ref) {
  final habits = (ref.watch(habitsStreamProvider).asData?.value ?? const [])
      .where((h) => !h.archived)
      .toList();
  final logsMap = ref.watch(logsByHabitProvider);
  final today = DateTime.now();
  final todayKey = DateHelpers.toIsoDay(today);

  var total = 0;
  var done = 0;
  for (final h in habits) {
    if (!h.isScheduledOn(today)) continue;
    total++;
    if (HabitStatsCalculator.isCompletedLog(h, logsMap[h.id]?[todayKey])) {
      done++;
    }
  }
  return (done: done, total: total);
});

class HabitsController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<({String? id, AppFailure? failure})> saveHabit(Habit habit) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) {
      return (id: null, failure: const AppFailure(message: 'Please sign in first.'));
    }
    state = const AsyncLoading();
    try {
      final id = await ref.read(habitsRepositoryProvider).saveHabit(uid, habit);
      state = const AsyncData(null);
      return (id: id, failure: null);
    } catch (e) {
      final failure = FailureMapper.fromException(e);
      state = AsyncError(failure, StackTrace.current);
      return (id: null, failure: failure);
    }
  }

  Future<void> setLog(
    Habit habit,
    DateTime date,
    HabitLogStatus status, {
    double? value,
  }) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref.read(habitsRepositoryProvider).saveLog(
          uid,
          habitId: habit.id,
          date: date,
          status: status,
          value: value,
        );
  }

  Future<void> toggleCell(Habit habit, DateTime date, HabitLog? current) async {
    final next = current?.status == HabitLogStatus.done
        ? HabitLogStatus.missed
        : HabitLogStatus.done;
    await setLog(habit, date, next);
  }

  Future<void> toggleSkip(Habit habit, DateTime date, HabitLog? current) async {
    final next = current?.status == HabitLogStatus.skipped
        ? HabitLogStatus.missed
        : HabitLogStatus.skipped;
    await setLog(habit, date, next);
  }

  Future<void> setArchived(String habitId, bool archived) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref.read(habitsRepositoryProvider).setArchived(uid, habitId, archived);
  }

  Future<void> reorder(List<Habit> ordered) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref.read(habitsRepositoryProvider).reorderHabits(uid, ordered);
  }

  Future<void> deleteHabit(String habitId) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref.read(habitsRepositoryProvider).deleteHabitWithLogs(uid, habitId);
  }
}

final habitsControllerProvider = AsyncNotifierProvider<HabitsController, void>(
  HabitsController.new,
);
