export 'date_helpers.dart';
export 'money_helpers.dart';

/// Small text formatting helpers shared across features.
abstract final class AppFormatters {
  /// Returns up to 2 uppercase initials from a person's name (e.g. "Rahul Sharma" -> "RS").
  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
