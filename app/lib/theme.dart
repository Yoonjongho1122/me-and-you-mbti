import 'package:flutter/material.dart';

/// 화면 설계(docs/screens.md)의 색을 한곳에 모은다.
class AppColors {
  static const background = Color(0xFFFFF9FC);
  static const ink = Color(0xFF2B2540);
  static const muted = Color(0xFF6A6280);
  static const mutedOnLavender = Color(0xFF574C75);
  static const primary = Color(0xFF6B4FD8);
  static const primaryText = Color(0xFF5B3FC4);
  static const border = Color(0xFFEEE6F5);
  static const fieldBorder = Color(0xFFE2D9EE);

  static const lavender = Color(0xFFB9A5F5);
  static const lavenderLight = Color(0xFFEFE9FD);
  static const pinkLight = Color(0xFFFFE8EE);
  static const pinkStrong = Color(0xFFE46F93);
  static const pinkText = Color(0xFF9A2F55);
  static const mintLight = Color(0xFFE3F7F0);
  static const mintText = Color(0xFF24584A);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      surface: AppColors.background,
    ),
    scaffoldBackgroundColor: AppColors.background,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.fieldBorder),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
    ),
  );
}
