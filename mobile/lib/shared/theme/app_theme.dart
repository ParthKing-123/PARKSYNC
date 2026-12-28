import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ParkSync Design System
/// Clean white mobile-first surfaces, vibrant ParkSync Yellow accents,
/// deep charcoal floating navigation, and crisp emerald availability indicators.
class AppTheme {
  // ── Core Brand Tokens ────────────────────────────────────────────────
  static const Color yellow          = Color(0xFFFFC815); // Primary ParkSync Yellow
  static const Color yellowHover     = Color(0xFFF2BC00); // Pressed / darker yellow
  static const Color yellowSoft      = Color(0xFFFFF8DC); // Soft cream tint
  static const Color yellowBorder    = Color(0xFFFFC815);

  static const Color charcoal        = Color(0xFF2D2D2D); // Floating nav & active chip
  static const Color charcoalDark    = Color(0xFF141414); // Logo tile & primary icons
  static const Color ink             = Color(0xFF111111); // Primary headline text

  // ── Neutral Surfaces ─────────────────────────────────────────────────
  static const Color white           = Color(0xFFFFFFFF);
  static const Color bgScaffold      = Color(0xFFF7F8FA); // Subtle off-white page bg
  static const Color bgMuted         = Color(0xFFF3F4F6); // Segmented track / secondary cards
  static const Color border          = Color(0xFFE5E7EB); // Subtle input/card border
  static const Color borderLight     = Color(0xFFF0F1F4);
  static const Color borderDark      = Color(0xFF2C2C2E);

  // ── Text Hierarchy ───────────────────────────────────────────────────
  static const Color textPrimary     = Color(0xFF111111);
  static const Color textSecondary   = Color(0xFF6B7280);
  static const Color textMuted       = Color(0xFF9CA3AF);

  // ── Semantic Status ──────────────────────────────────────────────────
  static const Color success         = Color(0xFF10B981); // Available / GPS Active / Nearby
  static const Color successSoft     = Color(0xFFD1FAE5);
  static const Color warning         = Color(0xFFF59E0B); // Full / Open Now
  static const Color warningSoft     = Color(0xFFFEF3C7);
  static const Color error           = Color(0xFFEF4444); // Closed / Logout / Error
  static const Color errorSoft       = Color(0xFFFEE2E2);
  static const Color evPink          = Color(0xFFEC4899); // EV chip icon
  static const Color evPinkSoft      = Color(0xFFFCE7F3);
  static const Color allBlue         = Color(0xFF2563EB); // All chip icon

  // ── Legacy Compatibility Aliases (for secondary screens not yet migrated) ─
  static const Color butter          = yellowSoft;
  static const Color butterCream     = white;
  static const Color butterElevated  = white;
  static const Color butterHighlight = white;
  static const Color forestGreen     = charcoalDark;
  static const Color forestGreenDark = ink;
  static const Color forestGreenLight = charcoal;
  static const Color forestEmerald   = success;
  static const Color forestBase      = Color(0xFF111111);
  static const Color forestElevated  = Color(0xFF262626);
  static const Color forestShadow    = Color(0xFF0A0A0A);
  static const Color forestSurface   = Color(0xFF1F1F1F);
  static const Color forestHighlight = Color(0xFF3A3A3A);
  static const Color amber           = yellow;
  static const Color accentGold      = yellow;
  static const Color cyan            = success;
  static const Color violet          = allBlue;

  static const Color bgBaseLight     = bgScaffold;
  static const Color bgSurfaceLight  = white;
  static const Color bgBaseDark      = Color(0xFF111111);
  static const Color bgSurfaceDark   = Color(0xFF1C1C1E);
  static const Color textPrimaryLight = textPrimary;
  static const Color textSecondaryLight = textSecondary;
  static const Color textMutedLight  = textMuted;
  static const Color textPrimaryDark = white;
  static const Color textSecondaryDark = Color(0xFFD1D5DB);
  static const Color textMutedDark   = Color(0xFF9CA3AF);

  static Color rateColor(bool isDark) => isDark ? yellow : ink;
  static Color brandAccent(bool isDark) => yellow;

  // ── Reusable Shadows ─────────────────────────────────────────────────
  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> floatingShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.14),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> softPillShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.06),
      blurRadius: 12,
      offset: const Offset(0, 3),
    ),
  ];

  static List<BoxShadow> neumorphicShadows({
    required bool isDark,
    double distance = 4.0,
    double blur = 12.0,
    double intensity = 1.0,
  }) =>
      [
        BoxShadow(
          color: Colors.black.withValues(alpha: (isDark ? 0.25 : 0.05) * intensity),
          blurRadius: blur,
          offset: Offset(0, distance),
        ),
      ];

  static List<BoxShadow> neumorphicPressedShadows({
    required bool isDark,
    double distance = 2.0,
    double blur = 6.0,
  }) =>
      [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
          blurRadius: blur,
          offset: Offset(0, distance),
        ),
      ];

  static BoxDecoration neumorphicBox({
    required bool isDark,
    bool isPressed = false,
    double radius = 16.0,
    Color? color,
    Border? border,
    bool useGradient = false,
  }) {
    return BoxDecoration(
      color: color ?? (isDark ? bgSurfaceDark : white),
      borderRadius: BorderRadius.circular(radius),
      border: border ?? Border.all(color: isDark ? borderDark : borderLight, width: 1),
      boxShadow: isPressed ? [] : cardShadow,
    );
  }

  // ── Light Theme (Primary ParkSync Experience) ────────────────────────
  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).copyWith(
      displayLarge: GoogleFonts.plusJakartaSans(
        color: textPrimary,
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        height: 1.15,
      ),
      displayMedium: GoogleFonts.plusJakartaSans(
        color: textPrimary,
        fontSize: 24,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      displaySmall: GoogleFonts.plusJakartaSans(
        color: textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      headlineMedium: GoogleFonts.plusJakartaSans(
        color: textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      headlineSmall: GoogleFonts.plusJakartaSans(
        color: textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: GoogleFonts.plusJakartaSans(
        color: textPrimary,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: GoogleFonts.plusJakartaSans(
        color: textPrimary,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        height: 1.4,
      ),
      bodyMedium: GoogleFonts.plusJakartaSans(
        color: textSecondary,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      bodySmall: GoogleFonts.plusJakartaSans(
        color: textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
      labelLarge: GoogleFonts.plusJakartaSans(
        color: ink,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: bgScaffold,
      primaryColor: yellow,
      colorScheme: const ColorScheme.light(
        primary: yellow,
        secondary: charcoal,
        tertiary: success,
        surface: white,
        surfaceContainerHighest: bgMuted,
        error: error,
        onPrimary: ink,
        onSecondary: white,
        onSurface: textPrimary,
        outline: border,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: ink),
        titleTextStyle: GoogleFonts.plusJakartaSans(
          color: ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: borderLight, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: yellow,
          foregroundColor: ink,
          elevation: 0,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: white,
        hintStyle: GoogleFonts.plusJakartaSans(
          color: textMuted,
          fontWeight: FontWeight.w400,
          fontSize: 15,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: yellow, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: error, width: 1.4),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: borderLight,
        thickness: 1,
        space: 1,
      ),
    );
  }

  // Keep light theme clean as primary theme even if system requests dark
  static ThemeData get darkTheme => lightTheme;
}
