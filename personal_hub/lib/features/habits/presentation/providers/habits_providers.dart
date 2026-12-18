import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/habits/data/habits_repository.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';
import 'package:personal_hub/features/habits/domain/habit_streak.dart';

final habitsRepositoryProvider = Provider<HabitsRepository>(
  (ref) => FirestoreHabitsRepository(ref.watch(firestoreProvider)),
);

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

/// Maps each habitId to the set of ISO dateKeys ("yyyy-MM-dd") marked done.
final doneDatesByHabitProvider = Provider<Map<String, Set<String>>>((ref) {
  final logs = ref.watch(habitLogsStreamProvider).asData?.value ?? const [];
  final result = <String, Set<String>>{};
  for (final log in logs) {
    if (!log.done) continue;
    result.putIfAbsent(log.habitId, () => <String>{}).add(log.dateKey);
  }
  return result;
});

/// Helper returning today's (done, total) scheduled habit counts for Home.
final todayHabitsSummaryProvider = Provider<({int done, int total})>((ref) {
  final habits = ref.watch(habitsStreamProvider).asData?.value ?? const [];
  final doneMap = ref.watch(doneDatesByHabitProvider);
  final today = DateTime.now();
  final todayKey =
      '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

  var total = 0;
  var done = 0;
  for (final h in habits) {
    if (!h.isScheduledOn(today)) continue;
    total++;
    if (doneMap[h.id]?.contains(todayKey) ?? false) {
      done++;
    }
  }
  return (done: done, total: total);
});

/// Computes the live streak for a given habit.
int computeHabitStreak(Habit habit, Map<String, Set<String>> doneMap) {
  return HabitStreakCalculator.calculateCurrentStreak(
    scheduledDays: habit.days,
    doneDateKeys: doneMap[habit.id] ?? const {},
    today: DateTime.now(),
  );
}

class HabitsController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<AppFailure?> saveHabit(Habit habit) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return const AppFailure(message: 'Please sign in first.');
    state = const AsyncLoading();
    try {
      await ref.read(habitsRepositoryProvider).saveHabit(uid, habit);
      state = const AsyncData(null);
      return null;
    } catch (e) {
      final failure = FailureMapper.fromException(e);
      state = AsyncError(failure, StackTrace.current);
      return failure;
    }
  }

  Future<void> toggleToday(Habit habit, bool currentlyDone) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref
        .read(habitsRepositoryProvider)
        .toggleHabitDone(uid, habit.id, DateTime.now(), !currentlyDone);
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
