/*
 * =============================================================================
 * File Name & Relative Path: wasl_flutter_app/lib/theme/wasl_theme.dart
 * Exact Purpose: Signature OLED Obsidian + Wasl Brand Palette, typography
 *   (Plus Jakarta Sans + Cairo), glassmorphic card decorations, and tier colors.
 * Connected Files & Dependencies: Used by main.dart, all screens, and widgets.
 * Key Classes: WaslColors, WaslTheme.
 * =============================================================================
 */

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class WaslColors {
  // Deep OLED Dark Canvas & Frosted Surfaces
  static const Color obsidian = Color(0xFF05070A);
  static const Color surface = Color(0xFF0D1117);
  static const Color surfaceElevated = Color(0xFF141B24);
  static const Color borderHairline = Color(0x1FFFFFFF);
  static const Color borderGlow = Color(0x4000F5D4);

  // Wasl Brand Primary Accents
  static const Color electricCyan = Color(0xFF00F5D4);
  static const Color royalViolet = Color(0xFF7C3AED);

  // Sound Classification Tiers
  static const Color tier1Danger = Color(0xFFFF2E54);
  static const Color tier2Attention = Color(0xFFF59E0B);
  static const Color tier2Sky = Color(0xFF38BDF8);
  static const Color tier3Normal = Color(0xFF10B981);

  // Typography
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);
}

class WaslTheme {
  static ThemeData buildTheme({required bool isArabic}) {
    final baseTextTheme = isArabic
        ? GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme)
        : GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme);

    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: WaslColors.obsidian,
      primaryColor: WaslColors.electricCyan,
      colorScheme: const ColorScheme.dark(
        primary: WaslColors.electricCyan,
        secondary: WaslColors.royalViolet,
        surface: WaslColors.surface,
        error: WaslColors.tier1Danger,
      ),
      textTheme: baseTextTheme.apply(
        bodyColor: WaslColors.textPrimary,
        displayColor: WaslColors.textPrimary,
      ),
      cardTheme: CardThemeData(
        color: WaslColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: WaslColors.borderHairline, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      useMaterial3: true,
    );
  }

  static BoxDecoration glassCard({Color? borderColor, Color? glowColor}) {
    return BoxDecoration(
      color: WaslColors.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: borderColor ?? WaslColors.borderHairline,
        width: 1,
      ),
      boxShadow: glowColor != null
          ? [
              BoxShadow(
                color: glowColor.withOpacity(0.18),
                blurRadius: 24,
                spreadRadius: 0,
              )
            ]
          : null,
    );
  }
}
