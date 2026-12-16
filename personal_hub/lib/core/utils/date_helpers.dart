import 'package:intl/intl.dart';

/// Pure local-date helpers used across Home, Habits, Money, Notes, and Reminders.
abstract final class DateHelpers {
  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  /// e.g. "Tue, 16 Dec"
  static String formatShortDate(DateTime date) {
    return DateFormat('EEE, d MMM').format(date);
  }

  /// e.g. "2026-12-16" (used as Firestore habitLog key suffix and date strings)
  static String toIsoDay(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  /// e.g. "December 2026"
  static String formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy').format(date);
  }

  /// Strips time so two dates can be compared by calendar day only.
  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }
}
