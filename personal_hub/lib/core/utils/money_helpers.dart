import 'package:intl/intl.dart';
import 'package:personal_hub/core/constants/app_constants.dart';

/// Pure integer-paise money helpers. Never uses `double` for money values.
abstract final class MoneyHelpers {
  static final NumberFormat _indianGrouping = NumberFormat('#,##,##0', AppConstants.defaultLocale);

  /// Formats [paise] using Indian numbering (e.g., 12500000 -> ₹1,25,000).
  /// Set [showPaise] to true to always show `.00`, or false to omit `.00` when zero.
  static String formatPaise(
    int paise, {
    String symbol = AppConstants.defaultCurrencySymbol,
    bool showPaise = false,
  }) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ AppConstants.paisePerRupee;
    final remPaise = absPaise % AppConstants.paisePerRupee;

    final groupedRupees = _indianGrouping.format(rupees);
    final decimalPart = (showPaise || remPaise != 0)
        ? '.${remPaise.toString().padLeft(2, '0')}'
        : '';

    return '${isNegative ? '-' : ''}$symbol$groupedRupees$decimalPart';
  }

  /// Formats [paise] with an explicit `+` or `-` sign for accessibility.
  static String formatSignedPaise(
    int paise, {
    required bool isPositive,
    String symbol = AppConstants.defaultCurrencySymbol,
    bool showPaise = false,
  }) {
    final formatted = formatPaise(paise.abs(), symbol: symbol, showPaise: showPaise);
    if (paise == 0) return formatted;
    return '${isPositive ? '+' : '-'}$formatted';
  }

  /// Parses a rupee string like "1,250.5" or "500" into integer paise without `double`.
  /// Returns null if the string is not a valid non-negative money amount.
  static int? parseRupeesToPaise(String raw) {
    final cleaned = raw.trim().replaceAll(',', '').replaceAll('₹', '');
    if (cleaned.isEmpty) return null;

    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(cleaned);
    if (match == null) return null;

    final rupees = int.tryParse(match.group(1)!);
    if (rupees == null) return null;

    final paiseStr = (match.group(2) ?? '').padRight(2, '0');
    final paise = int.tryParse(paiseStr) ?? 0;
    return (rupees * AppConstants.paisePerRupee) + paise;
  }
}
