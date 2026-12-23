import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';

class StreakRun {
  const StreakRun({
    required this.start,
    required this.end,
    required this.length,
  });

  final DateTime start;
  final DateTime end;
  final int length;
}

/// Pure streak and day-list helpers. Zero Flutter or Firebase imports.
abstract final class HabitStreakCalculator {
  /// Counts consecutive scheduled days completed walking backward from [today].
  /// - If [today] is scheduled and not done yet, starts from yesterday.
  /// - Non-scheduled days and skipped days never break the streak.
  static int calculateCurrentStreak({
    required List<int> scheduledDays,
    required Set<String> doneDateKeys,
    Set<String> skippedDateKeys = const {},
    required DateTime today,
  }) {
    if (scheduledDays.isEmpty) return 0;
    final daySet = scheduledDays.toSet();
    final todayOnly = DateHelpers.dateOnly(today);
    var streak = 0;

    for (var offset = 0; offset < 3650; offset++) {
      final date = DateTime(todayOnly.year, todayOnly.month, todayOnly.day - offset);
      if (!daySet.contains(date.weekday)) continue;

      final key = DateHelpers.toIsoDay(date);
      if (skippedDateKeys.contains(key)) continue;

      if (doneDateKeys.contains(key)) {
        streak++;
      } else if (offset == 0) {
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  /// Convenience overload computing streaks directly from [HabitLog] map.
  static int currentStreakFromLogs({
    required Habit habit,
    required Map<String, HabitLog> logsByDateKey,
    required DateTime today,
  }) {
    final doneKeys = <String>{};
    final skippedKeys = <String>{};
    for (final entry in logsByDateKey.entries) {
      final log = entry.value;
      if (log.status == HabitLogStatus.skipped) {
        skippedKeys.add(entry.key);
      } else if (habit.type == HabitType.measurable) {
        final v = log.value ?? (log.done ? habit.targetValue : 0);
        if (log.status == HabitLogStatus.done || habit.meetsTarget(v)) {
          if (log.status != HabitLogStatus.missed) {
            doneKeys.add(entry.key);
          }
        }
      } else if (log.done) {
        doneKeys.add(entry.key);
      }
    }
    return calculateCurrentStreak(
      scheduledDays: habit.days,
      doneDateKeys: doneKeys,
      skippedDateKeys: skippedKeys,
      today: today,
    );
  }

  /// Returns top [limit] longest streak runs sorted by length descending.
  static List<StreakRun> bestStreaks({
    required List<int> scheduledDays,
    required Set<String> doneDateKeys,
    Set<String> skippedDateKeys = const {},
    int limit = 10,
  }) {
    if (scheduledDays.isEmpty || doneDateKeys.isEmpty) return const [];
    final daySet = scheduledDays.toSet();
    final sortedKeys = doneDateKeys.toList()..sort();
    final first = DateTime.tryParse(sortedKeys.first);
    final last = DateTime.tryParse(sortedKeys.last);
    if (first == null || last == null) return const [];

    final runs = <StreakRun>[];
    DateTime? runStart;
    DateTime? runEnd;
    var runLen = 0;

    var cursor = DateHelpers.dateOnly(first);
    final endDay = DateHelpers.dateOnly(last);

    while (!cursor.isAfter(endDay)) {
      if (daySet.contains(cursor.weekday)) {
        final key = DateHelpers.toIsoDay(cursor);
        if (skippedDateKeys.contains(key)) {
          // Skipped days bridge a streak without adding to length.
        } else if (doneDateKeys.contains(key)) {
          runStart ??= cursor;
          runEnd = cursor;
          runLen++;
        } else if (runLen > 0) {
          runs.add(StreakRun(start: runStart!, end: runEnd!, length: runLen));
          runStart = null;
          runEnd = null;
          runLen = 0;
        }
      }
      cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
    }

    if (runLen > 0) {
      runs.add(StreakRun(start: runStart!, end: runEnd!, length: runLen));
    }

    runs.sort((a, b) {
      final byLen = b.length.compareTo(a.length);
      return byLen != 0 ? byLen : b.end.compareTo(a.end);
    });
    return runs.take(limit).toList();
  }

  /// Returns the last [count] local dates from oldest to [today].
  static List<DateTime> lastNDays(DateTime today, int count) {
    final t = DateHelpers.dateOnly(today);
    return List.generate(
      count,
      (i) => DateTime(t.year, t.month, t.day - (count - 1 - i)),
    );
  }

  /// Returns the last 7 local dates from oldest to [today].
  static List<DateTime> last7Days(DateTime today) => lastNDays(today, 7);
}
