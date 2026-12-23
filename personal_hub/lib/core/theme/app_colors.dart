import 'package:material_ui/material_ui.dart';

/// Design System V2 color tokens. Never hard-code colors in screens.
/// Zero purple hues and zero gradients anywhere in the app.
abstract final class AppColors {
  // Dark theme (default)
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkRaised = Color(0xFF2A2A2A);
  static const Color darkDivider = Color(0xFF3A3A3A);
  static const Color darkText = Color(0xFFEDEDED);
  static const Color darkTextSecondary = Color(0xFFA3A3A3);
  static const Color darkDisabled = Color(0xFF6B6B6B);
  static const Color darkAccent = Color(0xFF5AA9F6);
  static const Color darkAccentPressed = Color(0xFF3F8CD8);
  static const Color darkIncome = Color(0xFF4CAF7D);
  static const Color darkExpense = Color(0xFFE5604D);
  static const Color darkWarning = Color(0xFFE3B341);

  // Light theme
  static const Color lightBackground = Color(0xFFF4F4F2);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightRaised = Color(0xFFEDEDEA);
  static const Color lightDivider = Color(0xFFD9D9D4);
  static const Color lightText = Color(0xFF1A1A1A);
  static const Color lightTextSecondary = Color(0xFF5C5C5C);
  static const Color lightDisabled = Color(0xFF8C8C87);
  static const Color lightAccent = Color(0xFF1F6FC4);
  static const Color lightAccentPressed = Color(0xFF17579C);
  static const Color lightIncome = Color(0xFF1E8A57);
  static const Color lightExpense = Color(0xFFC8412F);
  static const Color lightWarning = Color(0xFF9A7000);

  // Fixed 12-color non-purple palette for habits, categories, accounts, notes
  static const List<Color> itemPalette = [
    Color(0xFFE5534B), // Red
    Color(0xFFE87E3E), // Orange
    Color(0xFFE59F3A), // Amber
    Color(0xFFD4B73B), // Yellow
    Color(0xFF84B84A), // Lime
    Color(0xFF4CAF7D), // Green
    Color(0xFF2EA89E), // Teal
    Color(0xFF38A9C7), // Cyan
    Color(0xFF5AA9F6), // Blue
    Color(0xFF9E7B66), // Brown
    Color(0xFF8E959E), // Grey
    Color(0xFFD95B7A), // Pink-red
  ];

  // Helper getters resolved from Brightness
  static Color accent(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkAccent : lightAccent;

  static Color income(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkIncome : lightIncome;

  static Color expense(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkExpense : lightExpense;

  static Color warning(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkWarning : lightWarning;

  static Color raised(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkRaised : lightRaised;

  static Color divider(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkDivider : lightDivider;

  static Color secondaryText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkTextSecondary
          : lightTextSecondary;
}
