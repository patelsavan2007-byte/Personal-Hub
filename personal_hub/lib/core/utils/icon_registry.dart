import 'package:material_ui/material_ui.dart';

/// Maps icon keys and saved codePoints to constant Material Icons so release
/// builds keep icon tree-shaking enabled and zero emojis are needed.
abstract final class IconRegistry {
  static const Map<String, IconData> byKey = {
    'water_drop': Icons.water_drop_rounded,
    'fitness_center': Icons.fitness_center_rounded,
    'menu_book': Icons.menu_book_rounded,
    'self_improvement': Icons.self_improvement_rounded,
    'directions_run': Icons.directions_run_rounded,
    'bedtime': Icons.bedtime_rounded,
    'code': Icons.code_rounded,
    'restaurant': Icons.restaurant_rounded,
    'directions_bus': Icons.directions_bus_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'receipt_long': Icons.receipt_long_rounded,
    'phone_android': Icons.phone_android_rounded,
    'celebration': Icons.celebration_rounded,
    'movie': Icons.movie_rounded,
    'home': Icons.home_rounded,
    'spa': Icons.spa_rounded,
    'checkroom': Icons.checkroom_rounded,
    'devices': Icons.devices_rounded,
    'category': Icons.category_rounded,
    'account_balance_wallet': Icons.account_balance_wallet_rounded,
    'account_balance': Icons.account_balance_rounded,
    'credit_card': Icons.credit_card_rounded,
    'savings': Icons.savings_rounded,
    'payments': Icons.payments_rounded,
    'qr_code': Icons.qr_code_rounded,
    'work': Icons.work_rounded,
    'card_giftcard': Icons.card_giftcard_rounded,
    'replay': Icons.replay_rounded,
    'add_circle': Icons.add_circle_rounded,
    'school': Icons.school_rounded,
    'favorite': Icons.favorite_rounded,
    'folder': Icons.folder_rounded,
    'star': Icons.star_rounded,
  };

  static List<IconData> get allIcons => byKey.values.toList(growable: false);

  static IconData fromKey(
    String? key, {
    IconData fallback = Icons.category_rounded,
  }) {
    if (key == null) return fallback;
    return byKey[key] ?? fallback;
  }

  static IconData fromCodePoint(
    int codePoint, {
    IconData fallback = Icons.category_rounded,
  }) {
    for (final icon in byKey.values) {
      if (icon.codePoint == codePoint) return icon;
    }
    return fallback;
  }

  static String keyFromCodePoint(int codePoint, {String fallback = 'category'}) {
    for (final entry in byKey.entries) {
      if (entry.value.codePoint == codePoint) return entry.key;
    }
    return fallback;
  }
}
