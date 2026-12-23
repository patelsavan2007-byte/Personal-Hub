/// Pure constants and mapping helpers for schema v2 defaults and migration.
/// No Flutter or Firebase imports so unit tests run standalone.
abstract final class SchemaV2Defaults {
  static const String cashAccountId = 'acct_cash';
  static const String bankAccountId = 'acct_bank';
  static const String upiAccountId = 'acct_upi';

  static const int defaultBlue = 0xFF5AA9F6;
  static const int defaultGreen = 0xFF4CAF7D;
  static const int defaultTeal = 0xFF2EA89E;
  static const int defaultOrange = 0xFFE87E3E;
  static const int defaultAmber = 0xFFE59F3A;
  static const int defaultRed = 0xFFE5534B;
  static const int defaultCyan = 0xFF38A9C7;
  static const int defaultLime = 0xFF84B84A;
  static const int defaultYellow = 0xFFD4B73B;
  static const int defaultBrown = 0xFF9E7B66;
  static const int defaultGrey = 0xFF8E959E;
  static const int defaultPinkRed = 0xFFD95B7A;

  static const List<Map<String, Object>> defaultAccounts = [
    {
      'id': cashAccountId,
      'name': 'Cash',
      'type': 'cash',
      'iconKey': 'payments',
      'colorValue': defaultGreen,
      'sortOrder': 0,
    },
    {
      'id': bankAccountId,
      'name': 'Bank',
      'type': 'bank',
      'iconKey': 'account_balance',
      'colorValue': defaultBlue,
      'sortOrder': 1,
    },
    {
      'id': upiAccountId,
      'name': 'UPI',
      'type': 'upi',
      'iconKey': 'qr_code',
      'colorValue': defaultTeal,
      'sortOrder': 2,
    },
  ];

  /// 14 expense + 5 income default categories.
  static const List<Map<String, Object>> defaultCategories = [
    // Expense (14)
    {'id': 'exp_food', 'name': 'Food', 'type': 'expense', 'iconKey': 'restaurant', 'colorValue': defaultOrange, 'sortOrder': 0},
    {'id': 'exp_transport', 'name': 'Transport', 'type': 'expense', 'iconKey': 'directions_bus', 'colorValue': defaultCyan, 'sortOrder': 1},
    {'id': 'exp_shopping', 'name': 'Shopping', 'type': 'expense', 'iconKey': 'shopping_bag', 'colorValue': defaultPinkRed, 'sortOrder': 2},
    {'id': 'exp_bills', 'name': 'Bills', 'type': 'expense', 'iconKey': 'receipt_long', 'colorValue': defaultRed, 'sortOrder': 3},
    {'id': 'exp_recharge', 'name': 'Recharge', 'type': 'expense', 'iconKey': 'phone_android', 'colorValue': defaultTeal, 'sortOrder': 4},
    {'id': 'exp_health', 'name': 'Health', 'type': 'expense', 'iconKey': 'favorite', 'colorValue': defaultGreen, 'sortOrder': 5},
    {'id': 'exp_education', 'name': 'Education', 'type': 'expense', 'iconKey': 'school', 'colorValue': defaultBlue, 'sortOrder': 6},
    {'id': 'exp_entertainment', 'name': 'Entertainment', 'type': 'expense', 'iconKey': 'movie', 'colorValue': defaultAmber, 'sortOrder': 7},
    {'id': 'exp_social', 'name': 'Social', 'type': 'expense', 'iconKey': 'celebration', 'colorValue': defaultYellow, 'sortOrder': 8},
    {'id': 'exp_home', 'name': 'Home', 'type': 'expense', 'iconKey': 'home', 'colorValue': defaultBrown, 'sortOrder': 9},
    {'id': 'exp_beauty', 'name': 'Beauty', 'type': 'expense', 'iconKey': 'spa', 'colorValue': defaultPinkRed, 'sortOrder': 10},
    {'id': 'exp_clothing', 'name': 'Clothing', 'type': 'expense', 'iconKey': 'checkroom', 'colorValue': defaultCyan, 'sortOrder': 11},
    {'id': 'exp_electronics', 'name': 'Electronics', 'type': 'expense', 'iconKey': 'devices', 'colorValue': defaultBlue, 'sortOrder': 12},
    {'id': 'exp_other', 'name': 'Other', 'type': 'expense', 'iconKey': 'category', 'colorValue': defaultGrey, 'sortOrder': 13},
    // Income (5)
    {'id': 'inc_pocket_money', 'name': 'Pocket money', 'type': 'income', 'iconKey': 'account_balance_wallet', 'colorValue': defaultGreen, 'sortOrder': 0},
    {'id': 'inc_salary', 'name': 'Salary', 'type': 'income', 'iconKey': 'work', 'colorValue': defaultBlue, 'sortOrder': 1},
    {'id': 'inc_gift', 'name': 'Gift', 'type': 'income', 'iconKey': 'card_giftcard', 'colorValue': defaultAmber, 'sortOrder': 2},
    {'id': 'inc_refund', 'name': 'Refund', 'type': 'income', 'iconKey': 'replay', 'colorValue': defaultTeal, 'sortOrder': 3},
    {'id': 'inc_other', 'name': 'Other', 'type': 'income', 'iconKey': 'add_circle', 'colorValue': defaultGrey, 'sortOrder': 4},
  ];

  /// Replaces old purple/indigo hex values with blue/pink-red from V2 palette.
  static int sanitizeColor(int? rawColor, {int fallback = defaultBlue}) {
    if (rawColor == null || rawColor == 0) return fallback;
    if (rawColor == 0xFF4F46E5 ||
        rawColor == 0xFF6366F1 ||
        rawColor == 0xFF3730A3) {
      return defaultBlue;
    }
    if (rawColor == 0xFF7C3AED) {
      return defaultPinkRed;
    }
    return rawColor;
  }

  /// Normalizes a category key for case-insensitive uniqueness checks.
  static String normalizeCategoryKey(String type, String name) {
    return '${type.trim().toLowerCase()}::${name.trim().toLowerCase()}';
  }
}
