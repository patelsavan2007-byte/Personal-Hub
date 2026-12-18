import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/features/reminders/data/models/reminder.dart';
import 'package:personal_hub/features/reminders/domain/reminder_scheduler_math.dart';

void main() {
  group('ReminderSchedulerMath', () {
    test('produces stable positive non-zero notification ids', () {
      final id1 = ReminderSchedulerMath.stableIdFromDocId('abc123');
      final id2 = ReminderSchedulerMath.stableIdFromDocId('abc123');
      final id3 = ReminderSchedulerMath.stableIdFromDocId('xyz789');

      expect(id1, id2);
      expect(id1, greaterThan(0));
      expect(id3, greaterThan(0));
      expect(id1, isNot(id3));
    });

    test('nextOccurrence handles one-time future, past, and disabled', () {
      final now = DateTime(2026, 12, 18, 10, 0);
      final future = Reminder(
        id: 'r1',
        title: 'Future',
        note: '',
        dateTime: DateTime(2026, 12, 18, 11, 0),
        repeat: ReminderRepeat.none,
        enabled: true,
      );
      expect(ReminderSchedulerMath.nextOccurrence(future, now), future.dateTime);

      final past = future.copyWith(dateTime: DateTime(2026, 12, 18, 9, 0));
      expect(ReminderSchedulerMath.nextOccurrence(past, now), isNull);

      final disabled = future.copyWith(enabled: false);
      expect(ReminderSchedulerMath.nextOccurrence(disabled, now), isNull);
    });

    test('nextOccurrence rolls daily reminder to tomorrow if time already passed', () {
      final now = DateTime(2026, 12, 18, 22, 0);
      final dailyPassed = Reminder(
        id: 'r2',
        title: 'Water',
        note: '',
        dateTime: DateTime(2026, 12, 10, 8, 30),
        repeat: ReminderRepeat.daily,
        enabled: true,
      );
      expect(
        ReminderSchedulerMath.nextOccurrence(dailyPassed, now),
        DateTime(2026, 12, 19, 8, 30),
      );

      final dailyLaterToday = dailyPassed.copyWith(
        dateTime: DateTime(2026, 12, 10, 23, 15),
      );
      expect(
        ReminderSchedulerMath.nextOccurrence(dailyLaterToday, now),
        DateTime(2026, 12, 18, 23, 15),
      );
    });
  });
}
