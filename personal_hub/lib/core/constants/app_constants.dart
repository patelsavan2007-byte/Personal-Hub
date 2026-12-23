/// Shared spacing, shape, currency, and motion constants on a 4/8/12/16/24 grid.
abstract final class AppConstants {
  static const String appName = 'Personal Hub';
  static const String appVersion = '2.0.0';
  static const int currentSchemaVersion = 2;

  // Spacing grid
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space24 = 24.0;

  // Shape radii (no pill shapes)
  static const double tableRadius = 4.0;
  static const double cardRadius = 8.0;
  static const double inputRadius = 8.0;
  static const double buttonRadius = 8.0;
  static const double sheetRadius = 12.0;
  static const double addButtonRadius = 12.0;

  // Minimum accessible tap target
  static const double minTapTarget = 48.0;

  // Functional motion duration (150 to 250 ms)
  static const Duration animDuration = Duration(milliseconds: 180);

  // Money rule: 1 Rupee = 100 Paise (always integer)
  static const int paisePerRupee = 100;
  static const String defaultCurrencyCode = 'INR';
  static const String defaultCurrencySymbol = '₹';
  static const String defaultLocale = 'en_IN';

  // Web OAuth client ID (client_type: 3) from android/app/google-services.json
  static const String googleServerClientId =
      '913718925067-9cubnj2t0hmueep4l9g74e99ol2538bo.apps.googleusercontent.com';

  // Maximum batch write size (safely below Firestore's 500 limit)
  static const int firestoreBatchSize = 400;

  // Maximum rows allowed per CSV import
  static const int maxCsvImportRows = 5000;

  // Supported currency codes and symbols
  static const Map<String, String> currencySymbols = {
    'INR': '₹',
    'USD': r'$',
    'EUR': '€',
    'GBP': '£',
  };

  static String symbolForCurrency(String code) {
    return currencySymbols[code] ?? defaultCurrencySymbol;
  }
}
