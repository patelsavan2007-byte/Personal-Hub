import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/features/habits/domain/habit_streak.dart';

void main() {
  group('HabitStreakCalculator', () {
    test('counts streak including today when today is done', () {
      final today = DateTime(2026, 12, 18); // Friday
      final streak = HabitStreakCalculator.calculateCurrentStreak(
        scheduledDays: const [1, 2, 3, 4, 5, 6, 7],
        doneDateKeys: const {'2026-12-18', '2026-12-17', '2026-12-16'},
        today: today,
      );
      expect(streak, 3);
    });

    test('keeps streak alive if today is scheduled but not done yet', () {
      final today = DateTime(2026, 12, 18);
      final streak = HabitStreakCalculator.calculateCurrentStreak(
        scheduledDays: const [1, 2, 3, 4, 5, 6, 7],
        doneDateKeys: const {'2026-12-17', '2026-12-16'},
        today: today,
      );
      expect(streak, 2);
    });

    test('skips non-scheduled days without breaking the streak', () {
      // Scheduled Mon (1), Wed (3), Fri (5). Today = Fri 2026-12-18.
      final today = DateTime(2026, 12, 18);
      final streak = HabitStreakCalculator.calculateCurrentStreak(
        scheduledDays: const [1, 3, 5],
        doneDateKeys: const {
          '2026-12-18', // Fri
          '2026-12-16', // Wed
          '2026-12-14', // Mon
        },
        today: today,
      );
      expect(streak, 3);
    });

    test('returns 0 when yesterday was missed', () {
      final today = DateTime(2026, 12, 18);
      final streak = HabitStreakCalculator.calculateCurrentStreak(
        scheduledDays: const [1, 2, 3, 4, 5, 6, 7],
        doneDateKeys: const {'2026-12-16'},
        today: today,
      );
      expect(streak, 0);
    });
  });
}
