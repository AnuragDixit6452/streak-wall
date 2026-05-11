import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ── Color palette ─────────────────────────────────────────────────────────────

abstract final class AppColors {
  static const Color background    = Color(0xFF0D0D0F);
  static const Color surface       = Color(0xFF1A1A1C);
  static const Color card          = Color(0xFF242426);
  static const Color border        = Color(0xFF3A3A3C);
  static const Color textPrimary   = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFAEAEB2);

  static const Color neonGreen    = Color(0xFF34D399);
  static const Color electricBlue = Color(0xFF60A5FA);
  static const Color neonPink     = Color(0xFFF472B6);
  static const Color neonOrange   = Color(0xFFFB923C);
  static const Color neonYellow   = Color(0xFFFBBF24);
  static const Color neonCyan     = Color(0xFF22D3EE);
  static const Color neonPurple   = Color(0xFFA78BFA);
  static const Color hotRed       = Color(0xFFF87171);

  // Ordered palette used in the color picker and ring rendering
  static const List<Color> ringPalette = [
    neonGreen, electricBlue, neonPink, neonOrange,
    neonYellow, neonCyan, neonPurple, hotRed,
  ];
}

// ── Spacing scale (8dp base grid) ────────────────────────────────────────────

abstract final class Spacing {
  static const double xs  = 4.0;
  static const double sm  = 8.0;
  static const double md  = 16.0;
  static const double lg  = 24.0;
  static const double xl  = 32.0;
  static const double xxl = 48.0;
}

// ── Global ThemeData ──────────────────────────────────────────────────────────

final ThemeData appTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: AppColors.background,

  colorScheme: const ColorScheme.dark(
    primary:                 AppColors.electricBlue,
    onPrimary:               Colors.white,
    secondary:               AppColors.neonGreen,
    onSecondary:             Colors.black,
    surface:                 AppColors.surface,
    onSurface:               AppColors.textPrimary,
    surfaceContainerHighest: AppColors.card,
    outline:                 AppColors.border,
    outlineVariant:          Color(0xFF2C2C2E),
    error:                   AppColors.hotRed,
    onError:                 Colors.white,
  ),

  textTheme: GoogleFonts.urbanistTextTheme(ThemeData.dark().textTheme),

  appBarTheme: AppBarTheme(
    backgroundColor: AppColors.background,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    titleTextStyle: GoogleFonts.urbanist(
      color: AppColors.textPrimary,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
    ),
    iconTheme: const IconThemeData(color: AppColors.textPrimary),
  ),

  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: AppColors.surface,
    indicatorColor: AppColors.electricBlue.withValues(alpha: 0.15),
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    height: 64,
    labelTextStyle: WidgetStateProperty.resolveWith((states) {
      final active = states.contains(WidgetState.selected);
      return GoogleFonts.urbanist(
        fontSize: 11,
        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
        color: active ? AppColors.electricBlue : AppColors.textSecondary,
      );
    }),
    iconTheme: WidgetStateProperty.resolveWith((states) {
      final active = states.contains(WidgetState.selected);
      return IconThemeData(
        color: active ? AppColors.electricBlue : AppColors.textSecondary,
        size: 22,
      );
    }),
  ),

  dividerTheme: const DividerThemeData(
    color: AppColors.border,
    thickness: 0.5,
  ),

  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColors.card,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: Spacing.md,
      vertical: Spacing.md,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.electricBlue, width: 1.5),
    ),
    labelStyle: GoogleFonts.urbanist(color: AppColors.textSecondary, fontSize: 14),
    hintStyle: GoogleFonts.urbanist(color: AppColors.textSecondary, fontSize: 14),
  ),

  cardTheme: CardThemeData(
    color: AppColors.card,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: AppColors.border, width: 0.5),
    ),
  ),

  snackBarTheme: SnackBarThemeData(
    backgroundColor: AppColors.card,
    contentTextStyle: GoogleFonts.urbanist(
      color: AppColors.textPrimary,
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    actionTextColor: AppColors.electricBlue,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    behavior: SnackBarBehavior.floating,
    elevation: 8,
    insetPadding: const EdgeInsets.symmetric(
      horizontal: Spacing.md,
      vertical: Spacing.sm,
    ),
  ),
);
