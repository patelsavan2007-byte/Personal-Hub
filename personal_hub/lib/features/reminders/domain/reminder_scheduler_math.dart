import 'package:personal_hub/features/reminders/data/models/reminder.dart';

/// Pure scheduling helpers (unit-testable without plugins or Firebase).
abstract final class ReminderSchedulerMath {
  /// Converts a Firestore document ID into a stable positive 31-bit integer
  /// suitable for both flutter_local_notifications and alarm (never 0 or -1).
  static int stableIdFromDocId(String docId) {
    var hash = 0x811c9dc5;
    for (final unit in docId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash <= 0 ? 1 : hash;
  }

  /// Returns the next local fire time after [now], or `null` if disabled or past.
  static DateTime? nextOccurrence(Reminder reminder, DateTime now) {
    if (!reminder.enabled) return null;

    if (reminder.repeat == ReminderRepeat.none) {
      return reminder.dateTime.isAfter(now) ? reminder.dateTime : null;
    }

    if (reminder.repeat == ReminderRepeat.daily) {
      final todayFire = DateTime(
        now.year,
        now.month,
        now.day,
        reminder.dateTime.hour,
        reminder.dateTime.minute,
      );
      if (todayFire.isAfter(now)) return todayFire;
      return DateTime(
        now.year,
        now.month,
        now.day + 1,
        reminder.dateTime.hour,
        reminder.dateTime.minute,
      );
    }

    // Weekly repeat on selected weekdays (1=Mon..7=Sun).
    final daySet = reminder.weekdays.isNotEmpty
        ? reminder.weekdays.where((d) => d >= 1 && d <= 7).toSet()
        : {reminder.dateTime.weekday};
    if (daySet.isEmpty) return null;

    for (var offset = 0; offset <= 7; offset++) {
      final candidate = DateTime(
        now.year,
        now.month,
        now.day + offset,
        reminder.dateTime.hour,
        reminder.dateTime.minute,
      );
      if (daySet.contains(candidate.weekday) && candidate.isAfter(now)) {
        return candidate;
      }
    }
    return null;
  }
}
