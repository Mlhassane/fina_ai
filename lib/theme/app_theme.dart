import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  // Helpers to fix existing references
  static Color get primaryBlue => AppColors.accent;
  static Color get primaryPurple => const Color(0xFF8B5CF6);
  static Color get surfaceDark => AppColors.surfaceDark;
  static Color get textWhite => AppColors.textMainDark;
  static Color get textGrey => AppColors.textSecDark;

  static ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.bgLight,
    primaryColor: AppColors.primary,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      secondary: AppColors.accent,
      surface: AppColors.surfaceLight,
      error: Color(0xFFEF4444),
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(color: AppColors.textMainLight, fontWeight: FontWeight.bold, fontSize: 32),
      displayMedium: TextStyle(color: AppColors.textMainLight, fontWeight: FontWeight.bold, fontSize: 24),
      bodyLarge: TextStyle(color: AppColors.textMainLight, fontSize: 16),
      bodyMedium: TextStyle(color: AppColors.textSecLight, fontSize: 14),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surfaceLight,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(32),
        side: BorderSide(color: Colors.black.withValues(alpha: 0.05)),
      ),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bgDark,
    primaryColor: AppColors.accent,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      secondary: AppColors.accent,
      surface: AppColors.surfaceDark,
      error: Color(0xFFEF4444),
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(color: AppColors.textMainDark, fontWeight: FontWeight.bold, fontSize: 32),
      displayMedium: TextStyle(color: AppColors.textMainDark, fontWeight: FontWeight.bold, fontSize: 24),
      bodyLarge: TextStyle(color: AppColors.textMainDark, fontSize: 16),
      bodyMedium: TextStyle(color: AppColors.textSecDark, fontSize: 14),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surfaceDark,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
    ),
  );
}
