import 'package:material_ui/material_ui.dart';

/// Central color palette. Never hard-code hex colors inside screens.
abstract final class AppColors {
  // Primary accent
  static const Color primary = Color(0xFF4F46E5); // Indigo
  static const Color primaryDark = Color(0xFF6366F1); // Slightly brighter indigo for dark mode
  static const Color primaryGradientEnd = Color(0xFF3730A3);

  // Light mode surfaces & text
  static const Color lightBackground = Color(0xFFF8F9FC);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF111827);
  static const Color lightTextSecondary = Color(0xFF6B7280);
  static const Color lightDivider = Color(0xFFE5E7EB);

  // Dark mode surfaces & text
  static const Color darkBackground = Color(0xFF0F1115);
  static const Color darkCard = Color(0xFF181B22);
  static const Color darkText = Color(0xFFF3F4F6);
  static const Color darkTextSecondary = Color(0xFF9CA3AF);
  static const Color darkDivider = Color(0xFF2A2F3A);

  // Semantic colors (always pair with +/- or text labels, never color alone)
  static const Color incomeGreen = Color(0xFF16A34A);
  static const Color expenseRed = Color(0xFFE11D48);
  static const Color warningAmber = Color(0xFFF59E0B);

  // Module icon tints (for small icon backgrounds and chart accents only)
  static const Color habitsTint = Color(0xFF0D9488); // Teal
  static const Color moneyTint = Color(0xFF4F46E5); // Indigo
  static const Color friendsTint = Color(0xFFEA580C); // Orange
  static const Color notesTint = Color(0xFFD97706); // Amber
  static const Color remindersTint = Color(0xFFE11D48); // Rose

  // Curated color options for habits, wallets, categories, and note cards
  static const List<Color> pickerPalette = [
    Color(0xFF4F46E5), // Indigo
    Color(0xFF0D9488), // Teal
    Color(0xFF16A34A), // Green
    Color(0xFFEA580C), // Orange
    Color(0xFFD97706), // Amber
    Color(0xFFE11D48), // Rose
    Color(0xFF7C3AED), // Violet
    Color(0xFF0284C7), // Sky
  ];
}
