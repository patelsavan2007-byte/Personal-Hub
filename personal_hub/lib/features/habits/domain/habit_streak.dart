import 'package:personal_hub/core/utils/date_helpers.dart';

/// Pure streak & schedule helpers (unit-testable without Firebase).
abstract final class HabitStreakCalculator {
  /// Counts consecutive scheduled days completed walking backward from [today].
  /// - If [today] is scheduled and NOT done yet, starts from yesterday so the
  ///   streak does not break until today ends.
  /// - Non-scheduled days are skipped and never break the streak.
  static int calculateCurrentStreak({
    required List<int> scheduledDays,
    required Set<String> doneDateKeys,
    required DateTime today,
  }) {
    if (scheduledDays.isEmpty) return 0;
    final daySet = scheduledDays.toSet();
    final todayOnly = DateHelpers.dateOnly(today);
    int streak = 0;

    for (var offset = 0; offset < 3650; offset++) {
      final date = DateTime(todayOnly.year, todayOnly.month, todayOnly.day - offset);
      if (!daySet.contains(date.weekday)) continue;

      final key = DateHelpers.toIsoDay(date);
      if (doneDateKeys.contains(key)) {
        streak++;
      } else if (offset == 0) {
        // Today is scheduled but still open — keep counting from yesterday.
        continue;
      } else {
        break;
      }
    }

    return streak;
  }

  /// Returns the last 7 local calendar dates from oldest (6 days ago) to [today].
  static List<DateTime> last7Days(DateTime today) {
    final t = DateHelpers.dateOnly(today);
    return List.generate(
      7,
      (i) => DateTime(t.year, t.month, t.day - (6 - i)),
    );
  }
}
