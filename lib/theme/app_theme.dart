import 'package:flutter/material.dart';

/// FieldOps Design System v5 — "Marketplace Teal", light theme.
///
/// Mirrors the Design System artifact's tokens.json 1:1. When that system's
/// tokens change, update the matching constant here and re-run the app —
/// there is no automatic sync between the two.
class AppTheme {
  AppTheme._();

  // Neutrals
  static const surfacePage = Color(0xFFF9F9F9);
  static const surfaceCard = Color(0xFFFFFFFF);
  static const border = Color(0xFFE0E0E0);
  static const textPrimary = Color(0xFF202020);
  static const textSecondary = Color(0xFF646464);
  static const textMuted = Color(0xFF8D8D8D);

  // Accent — Marketplace Teal
  static const accent = Color(0xFF12A594);
  static const accentInk = Color(0xFFFFFFFF);
  static const accentTint = Color(0xFFE0F8F3);
  static const accentHover = Color(0xFF008573);

  // Role identity colors — unchanged across palette iterations
  static const admin = Color(0xFF8E4EC6);
  static const adminInk = Color(0xFFFFFFFF);
  static const dispatcher = Color(0xFFF76B15);
  static const dispatcherInk = Color(0xFFFFFFFF);
  static const technician = Color(0xFFFFC53D);
  static const technicianInk = Color(0xFF4F3422);
  static const customer = Color(0xFFD6409F);
  static const customerInk = Color(0xFFFFFFFF);

  // Status
  static const success = Color(0xFF30A46C);
  static const successInk = Color(0xFFFFFFFF);
  static const danger = Color(0xFFE5484D);

  static const radiusSm = 8.0;
  static const radiusMd = 10.0;
  static const radiusLg = 14.0;
  static const radiusPill = 999.0;

  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: surfacePage,
      colorScheme: base.colorScheme.copyWith(
        primary: accent,
        onPrimary: accentInk,
        surface: surfaceCard,
        onSurface: textPrimary,
        error: danger,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: accent,
        foregroundColor: accentInk,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: accentInk,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceCard,
        hintStyle: const TextStyle(color: textMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: accent, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: accentInk,
          minimumSize: const Size.fromHeight(44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          minimumSize: const Size.fromHeight(40),
          side: const BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1),
    );
  }
}
