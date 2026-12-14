import 'package:flutter/material.dart';

class SoftsasiColors {
  static const navy = Color(0xFF0D162B);
  static const navySurface = Color(0xFF15203B);
  static const woodDark = Color(0xFF1B110A);
  static const coral = Color(0xFFF15D33);
  static const gold = Color(0xFFF7C93B);
  static const lavender = Color(0xFFA992F0);
  static const mint = Color(0xFF3FB890);
  static const cream = Color(0xFFFAF6EE);
  static const textMuted = Color(0xFF94A3B8);
}

ThemeData buildSoftsasiTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: SoftsasiColors.navy,
    colorScheme: const ColorScheme.dark(
      primary: SoftsasiColors.coral,
      secondary: SoftsasiColors.gold,
      surface: SoftsasiColors.navySurface,
      onPrimary: Colors.white,
      onSecondary: SoftsasiColors.navy,
      onSurface: SoftsasiColors.cream,
    ),
    cardTheme: CardThemeData(
      color: SoftsasiColors.navySurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.06),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SoftsasiColors.coral, width: 1.5),
      ),
    ),
  );
}
