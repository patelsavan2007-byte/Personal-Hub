/// Shared spacing, shape, currency, and motion constants on an 8px grid.
abstract final class AppConstants {
  static const String appName = 'Personal Hub';

  // 8px grid spacing tokens
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;

  // Shape radii
  static const double cardRadius = 16.0;
  static const double sheetRadius = 28.0;
  static const double inputRadius = 12.0;

  // Minimum accessible tap target (Material guideline)
  static const double minTapTarget = 48.0;

  // Standard motion duration (200-300 ms ease-out)
  static const Duration animDuration = Duration(milliseconds: 250);

  // Money rule: 1 Rupee = 100 Paise (stored as int, never double)
  static const int paisePerRupee = 100;
  static const String defaultCurrencySymbol = '₹';
  static const String defaultLocale = 'en_IN';
}
