import 'package:material_ui/material_ui.dart';

/// Maps saved icon codePoints back to constant Material Icons so release
/// builds keep icon tree-shaking enabled without missing glyphs.
abstract final class IconRegistry {
  static const List<IconData> allIcons = [
    Icons.water_drop_rounded,
    Icons.fitness_center_rounded,
    Icons.menu_book_rounded,
    Icons.self_improvement_rounded,
    Icons.directions_run_rounded,
    Icons.bedtime_rounded,
    Icons.code_rounded,
    Icons.restaurant_rounded,
    Icons.directions_bus_rounded,
    Icons.shopping_bag_rounded,
    Icons.receipt_long_rounded,
    Icons.phone_android_rounded,
    Icons.celebration_rounded,
    Icons.category_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.work_rounded,
    Icons.card_giftcard_rounded,
    Icons.add_circle_rounded,
    Icons.school_rounded,
    Icons.favorite_rounded,
    Icons.folder_rounded,
    Icons.star_rounded,
    Icons.movie_rounded,
  ];

  static IconData fromCodePoint(
    int codePoint, {
    IconData fallback = Icons.category_rounded,
  }) {
    for (final icon in allIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    return fallback;
  }
}
