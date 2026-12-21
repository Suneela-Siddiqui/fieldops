import 'package:flutter/material.dart';

/// FieldOps design tokens.
///
/// Mirrors the "FieldOps Web App" design (deep teal on a cool neutral
/// scale, Plus Jakarta Sans + IBM Plex Mono). The same tokens drive the
/// web layout and the phone layout, so Android, iOS and web stay one
/// product. There is no automatic sync with the design file: when a token
/// changes there, update the matching constant here by hand.
class AppTheme {
  AppTheme._();

  // Typefaces (bundled under assets/fonts, so nothing is fetched at runtime)
  static const fontSans = 'PlusJakartaSans';
  static const fontMono = 'IBMPlexMono';

  // Neutrals
  static const surfacePage = Color(0xFFF7F8FA);
  static const surfaceCard = Color(0xFFFFFFFF);
  static const surfaceSunken = Color(0xFFFCFCFD);
  static const surfaceSelected = Color(0xFFF2F4F7);
  static const surfaceInk = Color(0xFF101828); // dark brand panel
  static const surfaceInkRaised = Color(0xFF1D2939);
  static const border = Color(0xFFE4E7EC);
  static const borderSubtle = Color(0xFFF2F4F7);
  static const borderInput = Color(0xFFD0D5DD);
  static const textPrimary = Color(0xFF101828);
  static const textBody = Color(0xFF344054);
  static const textSecondary = Color(0xFF667085);
  static const textMuted = Color(0xFF98A2B3);
  static const textFaint = Color(0xFF475467);

  // Accent: deep teal
  static const accent = Color(0xFF0E7C86);
  static const accentInk = Color(0xFFFFFFFF);
  static const accentTint = Color(0xFFE6F4F5);
  static const accentTintStrong = Color(0xFFF6FCFC);
  static const accentHover = Color(0xFF0A5A61);

  // Status
  static const success = Color(0xFF067647);
  static const successTint = Color(0xFFECFDF3);
  static const warning = Color(0xFFB54708);
  static const warningTint = Color(0xFFFFFAF0);
  static const danger = Color(0xFFB42318);
  static const dangerTint = Color(0xFFFEF3F2);

  // Radii
  static const radiusSm = 9.0;
  static const radiusMd = 11.0;
  static const radiusLg = 14.0;
  static const radiusXl = 18.0;
  static const radiusPill = 999.0;

  static const cardShadow = [
    BoxShadow(color: Color(0x0D101828), blurRadius: 2, offset: Offset(0, 1)),
  ];

  /// Small monospaced label used for ids, serials and timestamps.
  static const mono = TextStyle(fontFamily: fontMono, fontSize: 13, color: textSecondary);

  /// Uppercase eyebrow label ("PROBLEM DESCRIPTION", table headers…).
  static const eyebrow = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
    color: textMuted,
  );

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: fontSans,
      colorScheme: ColorScheme.fromSeed(seedColor: accent).copyWith(
        primary: accent,
        onPrimary: accentInk,
        surface: surfaceCard,
        onSurface: textPrimary,
        error: danger,
      ),
    );
    OutlineInputBorder outline(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );
    return base.copyWith(
      scaffoldBackgroundColor: surfacePage,
      textTheme: base.textTheme.apply(bodyColor: textPrimary, displayColor: textPrimary),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceCard,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        shape: Border(bottom: BorderSide(color: border)),
        titleTextStyle: TextStyle(
          fontFamily: fontSans,
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceCard,
        hintStyle: const TextStyle(color: textMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: outline(borderInput),
        enabledBorder: outline(borderInput),
        focusedBorder: outline(accent, 1.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: accentInk,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          textStyle: const TextStyle(fontFamily: fontSans, fontSize: 16, fontWeight: FontWeight.w600),
          elevation: 0,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: accentInk,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMd)),
          textStyle: const TextStyle(fontFamily: fontSans, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textBody,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
          side: const BorderSide(color: borderInput),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMd)),
          textStyle: const TextStyle(fontFamily: fontSans, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(fontFamily: fontSans, fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceCard,
        surfaceTintColor: Colors.transparent,
        indicatorColor: accentTint,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontFamily: fontSans, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1, space: 1),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: surfaceInk,
      ),
    );
  }
}
