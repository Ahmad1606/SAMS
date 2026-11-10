import 'package:flutter/material.dart';

/// Dark "PUPUK Connect" palette taken from the SRS wireframes.
class AppColors {
  static const bg = Color(0xFF0E1320);
  static const surface = Color(0xFF171E2E);
  static const surface2 = Color(0xFF212A3D);
  static const border = Color(0xFF2C3650);
  static const primary = Color(0xFF9DB2FF);
  static const accent = Color(0xFFF5B83D);
  static const success = Color(0xFF4ADE80);
  static const warning = Color(0xFFFBBF24);
  static const danger = Color(0xFFF87171);
  static const info = Color(0xFF60A5FA);
  static const muted = Color(0xFF94A3B8);
  static const text = Color(0xFFE5E7EB);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF4F6BED),
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.primary,
    onPrimary: const Color(0xFF0E1630),
    secondary: AppColors.accent,
    surface: AppColors.bg,
    surfaceContainerLowest: AppColors.bg,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.surface,
    surfaceContainerHigh: AppColors.surface2,
    surfaceContainerHighest: AppColors.surface2,
    outlineVariant: AppColors.border,
    error: AppColors.danger,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.text),
    ),
  );
}

/// Standard filled input decoration used across forms.
InputDecoration deco(String label, {String? hint, Widget? prefix, String? helper, String? error}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: helper,
    errorText: error,
    prefixIcon: prefix,
    filled: true,
    fillColor: AppColors.surface2,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.border),
    ),
  );
}
