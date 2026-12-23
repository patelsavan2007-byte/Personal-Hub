import 'package:intl/intl.dart';
import 'package:personal_hub/core/constants/app_constants.dart';

/// Pure integer-paise money helpers. Never uses double for money math.
abstract final class MoneyHelpers {
  static final NumberFormat _indianGrouping = NumberFormat(
    '#,##,##0',
    AppConstants.defaultLocale,
  );

  /// Formats [paise] with Indian grouping and always two decimals (e.g. ₹1,368.00).
  static String formatPaise(
    int paise, {
    String symbol = AppConstants.defaultCurrencySymbol,
  }) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ AppConstants.paisePerRupee;
    final remPaise = absPaise % AppConstants.paisePerRupee;
    final grouped = _indianGrouping.format(rupees);
    final dec = remPaise.toString().padLeft(2, '0');
    return '${isNegative ? '-' : ''}$symbol$grouped.$dec';
  }

  /// Formats [paise] with explicit + or - sign for accessibility.
  static String formatSignedPaise(
    int paise, {
    required bool isPositive,
    String symbol = AppConstants.defaultCurrencySymbol,
  }) {
    final formatted = formatPaise(paise.abs(), symbol: symbol);
    if (paise == 0) return formatted;
    return '${isPositive ? '+' : '-'}$formatted';
  }

  /// Formats [paise] as plain decimal rupees with 2 digits for CSV export (e.g. 1368.00).
  static String formatRupeesPlain(int paise) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ AppConstants.paisePerRupee;
    final remPaise = absPaise % AppConstants.paisePerRupee;
    return '${isNegative ? '-' : ''}$rupees.${remPaise.toString().padLeft(2, '0')}';
  }

  /// Formats [paise] as an editable input string (omits .00 when whole).
  static String toInputString(int paise) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ AppConstants.paisePerRupee;
    final remPaise = absPaise % AppConstants.paisePerRupee;
    final prefix = isNegative ? '-' : '';
    return remPaise == 0
        ? '$prefix$rupees'
        : '$prefix$rupees.${remPaise.toString().padLeft(2, '0')}';
  }

  /// Parses a rupee string like "1,368.50", "1368.5" or "500" into integer paise.
  /// Rejects negative input unless [allowNegative] is true. Never uses double.
  static int? parseRupeesToPaise(String raw, {bool allowNegative = false}) {
    var cleaned = raw.trim().replaceAll(',', '').replaceAll('₹', '').replaceAll(' ', '');
    if (cleaned.isEmpty) return null;

    var isNegative = false;
    if (cleaned.startsWith('-')) {
      if (!allowNegative) return null;
      isNegative = true;
      cleaned = cleaned.substring(1);
    } else if (cleaned.startsWith('+')) {
      cleaned = cleaned.substring(1);
    }

    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(cleaned);
    if (match == null) return null;

    final rupees = int.tryParse(match.group(1)!);
    if (rupees == null) return null;

    final paiseStr = (match.group(2) ?? '').padRight(2, '0');
    final remPaise = int.tryParse(paiseStr) ?? 0;
    final total = (rupees * AppConstants.paisePerRupee) + remPaise;
    return isNegative ? -total : total;
  }
}
