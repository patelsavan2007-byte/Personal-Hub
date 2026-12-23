import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Inter typography scale with tabular figures for amounts and table columns.
abstract final class AppTextStyles {
  static TextTheme buildTextTheme({
    required Color primaryColor,
    required Color secondaryColor,
    required Color accentColor,
  }) {
    final base = GoogleFonts.interTextTheme();

    return base.copyWith(
      // Large amount: 28 semibold tabular
      displaySmall: GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: primaryColor,
        letterSpacing: -0.4,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      // Screen title: 20 semibold
      headlineMedium: GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: primaryColor,
        letterSpacing: -0.2,
      ),
      // Card / item title: 16 semibold
      titleLarge: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      // Item label / subtitle emphasis: 14 semibold
      titleMedium: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: primaryColor,
      ),
      // Section title: 14 semibold in accent color
      titleSmall: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: accentColor,
      ),
      // Body: 14 to 16 regular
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
      labelSmall: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: secondaryColor,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }

  /// Applies tabular digits so columns of amounts line up cleanly.
  static TextStyle tabularAmount(TextStyle? base, {Color? color}) {
    return (base ?? GoogleFonts.inter()).copyWith(
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
