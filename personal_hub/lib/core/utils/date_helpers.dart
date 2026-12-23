import 'package:intl/intl.dart';

/// Pure local-date helpers used across all modules.
abstract final class DateHelpers {
  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  /// e.g. "Tue, 22 Dec"
  static String formatShortDate(DateTime date) {
    return DateFormat('EEE, d MMM').format(date);
  }

  /// e.g. "Dec 20, Sunday"
  static String formatDayHeader(DateTime date) {
    return DateFormat('MMM d, EEEE').format(date);
  }

  /// e.g. "Dec 20"
  static String formatMonthDay(DateTime date) {
    return DateFormat('MMM d').format(date);
  }

  /// e.g. "Dec 20, 9:06 PM"
  static String formatEdited(DateTime date) {
    return DateFormat('MMM d, h:mm a').format(date);
  }

  /// e.g. "TUE"
  static String weekdayShortUpper(DateTime date) {
    return DateFormat('EEE').format(date).toUpperCase();
  }

  /// e.g. "2026-12-22"
  static String toIsoDay(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// e.g. "20261222"
  static String toCompactDay(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }

  /// e.g. "December 2026"
  static String formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy').format(date);
  }

  /// Strips time to compare local calendar days only.
  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// e.g. "Today", "Yesterday", "5 days ago", "Dec 2"
  static String formatRelativeDay(DateTime? date, {DateTime? now}) {
    if (date == null) return 'No activity yet';
    final ref = dateOnly(now ?? DateTime.now());
    final target = dateOnly(date);
    final diff = ref.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff > 1 && diff < 30) return '$diff days ago';
    if (diff < 0) return formatShortDate(date);
    return DateFormat('MMM d, yyyy').format(date);
  }

  /// Formats local DateTime as ISO 8601 with timezone offset, e.g. 2026-12-22T21:30:00+05:30.
  static String formatIsoWithOffset(DateTime dt) {
    final local = dt.toLocal();
    final off = local.timeZoneOffset;
    final sign = off.isNegative ? '-' : '+';
    final absMin = off.inMinutes.abs();
    final oh = (absMin ~/ 60).toString().padLeft(2, '0');
    final om = (absMin % 60).toString().padLeft(2, '0');
    final y = local.year.toString().padLeft(4, '0');
    final mo = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final mi = local.minute.toString().padLeft(2, '0');
    final s = local.second.toString().padLeft(2, '0');
    return '$y-$mo-${d}T$h:$mi:$s$sign$oh:$om';
  }
}
