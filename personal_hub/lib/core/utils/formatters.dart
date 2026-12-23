export 'date_helpers.dart';
export 'money_helpers.dart';

/// Shared text formatting helpers.
abstract final class AppFormatters {
  /// Returns up to 2 uppercase initials (e.g. "Savan Patel" -> "SP").
  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// Counts words in plain text (used in Note editor footer).
  static int wordCount(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }
}
