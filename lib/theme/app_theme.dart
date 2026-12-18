import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const terracotta = Color(0xFFE76F51);
  static const saffron = Color(0xFFF4A261);
  static const basil = Color(0xFF6A994E);
  static const cream = Color(0xFFFFF8F0);
  static const cocoa = Color(0xFF3D2B1F);
  static const darkBg = Color(0xFF1C1512);
  static const darkCard = Color(0xFF2B211C);
}

ThemeData buildTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;

  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.terracotta,
    brightness: brightness,
  ).copyWith(
    primary: isDark ? AppColors.saffron : AppColors.terracotta,
    onPrimary: isDark ? AppColors.cocoa : Colors.white,
    secondary: AppColors.saffron,
    tertiary: AppColors.basil,
    surface: isDark ? AppColors.darkBg : AppColors.cream,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: isDark ? AppColors.darkCard : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
    ),
    chipTheme: const ChipThemeData(
      shape: StadiumBorder(),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? AppColors.darkCard : Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.bold),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
    ),
  );
}