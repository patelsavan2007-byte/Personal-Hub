import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';
import 'package:personal_hub/features/habits/domain/habit_stats.dart';
import 'package:personal_hub/features/habits/domain/habit_streak.dart';

void main() {
  group('HabitStatsCalculator and HabitStreakCalculator', () {
    test('computes recency-weighted score and deltas', () {
      const habit = Habit(id: 'h1', name: 'Read', days: [1, 2, 3, 4, 5, 6, 7]);
      final today = DateTime(2026, 12, 20);
      final logs = <String, HabitLog>{
        for (var i = 0; i < 10; i++)
          DateHelpers.toIsoDay(DateTime(2026, 12, 20 - i)): HabitLog(
            id: 'h1_$i',
            habitId: 'h1',
            dateKey: DateHelpers.toIsoDay(DateTime(2026, 12, 20 - i)),
            status: HabitLogStatus.done,
          ),
      };

      final overview = HabitStatsCalculator.computeOverview(
        habit: habit,
        logsByDateKey: logs,
        today: today,
      );
      expect(overview.score, greaterThan(50));
      expect(overview.monthChange, overview.score);
      expect(overview.yearChange, overview.score);
      expect(overview.totalCompletions, 10);
      expect(overview.currentStreak, 10);
    });

    test('handles measurable target atLeast and atMost', () {
      const atLeast = Habit(
        id: 'm1',
        name: 'Study',
        type: HabitType.measurable,
        targetValue: 2,
        targetKind: TargetKind.atLeast,
        unit: 'hour',
      );
      expect(atLeast.meetsTarget(2), isTrue);
      expect(atLeast.meetsTarget(1.5), isFalse);

      const atMost = Habit(
        id: 'm2',
        name: 'Sugar',
        type: HabitType.measurable,
        targetValue: 30,
        targetKind: TargetKind.atMost,
        unit: 'g',
      );
      expect(atMost.meetsTarget(25), isTrue);
      expect(atMost.meetsTarget(35), isFalse);
    });

    test('skipped days bridge streaks and bestStreaks returns top runs', () {
      final runs = HabitStreakCalculator.bestStreaks(
        scheduledDays: const [1, 2, 3, 4, 5, 6, 7],
        doneDateKeys: const {
          '2026-12-01',
          '2026-12-02',
          '2026-12-04',
          '2026-12-10',
        },
        skippedDateKeys: const {'2026-12-03'},
      );
      expect(runs.length, 2);
      expect(runs.first.length, 3);
      expect(runs.last.length, 1);
    });
  });
}
