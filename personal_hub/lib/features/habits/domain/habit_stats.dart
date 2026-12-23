import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';
import 'package:personal_hub/features/habits/domain/habit_streak.dart';

class HabitOverviewStats {
  const HabitOverviewStats({
    required this.score,
    required this.monthChange,
    required this.yearChange,
    required this.totalCompletions,
    required this.currentStreak,
  });

  final int score;
  final int monthChange;
  final int yearChange;
  final int totalCompletions;
  final int currentStreak;
}

class PeriodPoint {
  const PeriodPoint({required this.label, required this.value});
  final String label;
  final double value;
}

/// Pure score, chart series, and frequency matrix helpers.
///
/// Score formula:
/// Over the last 30 scheduled days up to `asOf` (skipping `skipped` entries),
/// each day i from oldest (weight = 1) to newest (weight = N) receives linear
/// recency weight w_i = i so recent days carry more weight.
/// score = round(100 * sum(w_i for completed days) / sum(w_i for evaluated days)).
abstract final class HabitStatsCalculator {
  static bool isCompletedLog(Habit habit, HabitLog? log) {
    if (log == null) return false;
    if (log.status == HabitLogStatus.skipped || log.status == HabitLogStatus.missed) {
      return false;
    }
    if (habit.type == HabitType.measurable) {
      final val = log.value ?? (log.done ? habit.targetValue : 0);
      return habit.meetsTarget(val);
    }
    return log.done;
  }

  static int computeScore({
    required Habit habit,
    required Map<String, HabitLog> logsByDateKey,
    required DateTime asOf,
    int windowScheduledDays = 30,
  }) {
    if (habit.days.isEmpty) return 0;
    final daySet = habit.days.toSet();
    final ref = DateHelpers.dateOnly(asOf);
    final evaluated = <bool>[];

    for (var offset = 0; offset < 365 && evaluated.length < windowScheduledDays; offset++) {
      final date = DateTime(ref.year, ref.month, ref.day - offset);
      if (!daySet.contains(date.weekday)) continue;
      final key = DateHelpers.toIsoDay(date);
      final log = logsByDateKey[key];
      if (log?.status == HabitLogStatus.skipped) continue;
      evaluated.add(isCompletedLog(habit, log));
    }

    if (evaluated.isEmpty) return 0;
    // Reverse so oldest gets weight 1 and newest gets weight N.
    final oldestFirst = evaluated.reversed.toList();
    var weightedDone = 0;
    var totalWeight = 0;
    for (var i = 0; i < oldestFirst.length; i++) {
      final w = i + 1;
      totalWeight += w;
      if (oldestFirst[i]) weightedDone += w;
    }
    if (totalWeight == 0) return 0;
    return ((weightedDone * 100) / totalWeight).round().clamp(0, 100);
  }

  static HabitOverviewStats computeOverview({
    required Habit habit,
    required Map<String, HabitLog> logsByDateKey,
    required DateTime today,
  }) {
    final nowScore = computeScore(
      habit: habit,
      logsByDateKey: logsByDateKey,
      asOf: today,
    );
    final monthAgoScore = computeScore(
      habit: habit,
      logsByDateKey: logsByDateKey,
      asOf: DateTime(today.year, today.month, today.day - 30),
    );
    final yearAgoScore = computeScore(
      habit: habit,
      logsByDateKey: logsByDateKey,
      asOf: DateTime(today.year, today.month, today.day - 365),
    );

    var total = 0;
    for (final log in logsByDateKey.values) {
      if (isCompletedLog(habit, log)) total++;
    }

    final streak = HabitStreakCalculator.currentStreakFromLogs(
      habit: habit,
      logsByDateKey: logsByDateKey,
      today: today,
    );

    return HabitOverviewStats(
      score: nowScore,
      monthChange: nowScore - monthAgoScore,
      yearChange: nowScore - yearAgoScore,
      totalCompletions: total,
      currentStreak: streak,
    );
  }

  /// Score trend points for Week (7d), Month (6 x 5d), or Year (12 months).
  static List<PeriodPoint> scoreSeries({
    required Habit habit,
    required Map<String, HabitLog> logsByDateKey,
    required DateTime today,
    required String period, // week | month | year
  }) {
    final t = DateHelpers.dateOnly(today);
    if (period == 'week') {
      return List.generate(7, (i) {
        final d = DateTime(t.year, t.month, t.day - (6 - i));
        return PeriodPoint(
          label: DateHelpers.weekdayShortUpper(d).substring(0, 1),
          value: computeScore(habit: habit, logsByDateKey: logsByDateKey, asOf: d).toDouble(),
        );
      });
    }
    if (period == 'year') {
      return List.generate(12, (i) {
        final d = DateTime(t.year, t.month - (11 - i), 15);
        const months = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
        return PeriodPoint(
          label: months[d.month - 1],
          value: computeScore(habit: habit, logsByDateKey: logsByDateKey, asOf: d).toDouble(),
        );
      });
    }
    return List.generate(6, (i) {
      final d = DateTime(t.year, t.month, t.day - (5 - i) * 5);
      return PeriodPoint(
        label: '${d.day}/${d.month}',
        value: computeScore(habit: habit, logsByDateKey: logsByDateKey, asOf: d).toDouble(),
      );
    });
  }

  /// Completion count bars per period for Week (7d), Month (4 weeks), or Year (12 months).
  static List<PeriodPoint> historyBars({
    required Habit habit,
    required Map<String, HabitLog> logsByDateKey,
    required DateTime today,
    required String period, // week | month | year
  }) {
    final t = DateHelpers.dateOnly(today);
    if (period == 'week') {
      return List.generate(7, (i) {
        final d = DateTime(t.year, t.month, t.day - (6 - i));
        final log = logsByDateKey[DateHelpers.toIsoDay(d)];
        final v = habit.type == HabitType.measurable
            ? (log?.value ?? (log?.done == true ? habit.targetValue : 0.0))
            : (isCompletedLog(habit, log) ? 1.0 : 0.0);
        return PeriodPoint(
          label: DateHelpers.weekdayShortUpper(d).substring(0, 1),
          value: v,
        );
      });
    }
    if (period == 'year') {
      const months = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
      return List.generate(12, (i) {
        final mDate = DateTime(t.year, t.month - (11 - i), 1);
        var count = 0.0;
        for (final entry in logsByDateKey.entries) {
          final parsed = DateTime.tryParse(entry.key);
          if (parsed == null) continue;
          if (parsed.year == mDate.year && parsed.month == mDate.month) {
            if (isCompletedLog(habit, entry.value)) count += 1;
          }
        }
        return PeriodPoint(label: months[mDate.month - 1], value: count);
      });
    }
    // Month: 4 rolling 7-day weeks
    return List.generate(4, (w) {
      var count = 0.0;
      for (var dOff = 0; dOff < 7; dOff++) {
        final d = DateTime(t.year, t.month, t.day - ((3 - w) * 7 + dOff));
        if (isCompletedLog(habit, logsByDateKey[DateHelpers.toIsoDay(d)])) {
          count += 1;
        }
      }
      return PeriodPoint(label: 'W${w + 1}', value: count);
    });
  }

  /// Dot matrix of completions by month (0..11 = Jan..Dec) and weekday (1..7).
  static Map<int, Map<int, int>> frequencyMatrix({
    required Habit habit,
    required Map<String, HabitLog> logsByDateKey,
  }) {
    final matrix = <int, Map<int, int>>{
      for (var m = 1; m <= 12; m++)
        m: {for (var w = 1; w <= 7; w++) w: 0},
    };
    for (final entry in logsByDateKey.entries) {
      if (!isCompletedLog(habit, entry.value)) continue;
      final dt = DateTime.tryParse(entry.key);
      if (dt == null) continue;
      matrix[dt.month]![dt.weekday] = (matrix[dt.month]![dt.weekday] ?? 0) + 1;
    }
    return matrix;
  }
}
