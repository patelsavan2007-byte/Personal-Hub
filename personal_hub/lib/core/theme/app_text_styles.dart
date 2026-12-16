import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Inter typography scale with tabular figures for aligned numbers.
abstract final class AppTextStyles {
  static TextTheme buildTextTheme(Color primaryColor, Color secondaryColor) {
    final base = GoogleFonts.interTextTheme();

    return base.copyWith(
      // Balance / hero numbers: 32 bold, tabular digits
      displaySmall: GoogleFonts.inter(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: primaryColor,
        letterSpacing: -0.5,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      // Screen title: 24 semibold
      headlineMedium: GoogleFonts.inter(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: primaryColor,
        letterSpacing: -0.3,
      ),
      // Section title: 18 semibold
      titleLarge: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      // Body: 14-16 regular
      bodyLarge: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: primaryColor,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: primaryColor,
      ),
      // Caption: 12 regular
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: secondaryColor,
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
    );
  }

  /// Helper style for inline currency amounts so columns of digits line up.
  static TextStyle tabularAmount(TextStyle? base, {Color? color}) {
    return (base ?? GoogleFonts.inter()).copyWith(
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
