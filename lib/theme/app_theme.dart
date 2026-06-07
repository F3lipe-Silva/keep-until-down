import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFF121317);
  static const Color primary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFC3F400);
  static const Color surfaceContainer = Color(0xFF1E1F23);
  static const Color surfaceContainerHigh = Color(0xFF292A2E);
  static const Color onSurfaceVariant = Color(0xFFC4C9AC);
  static const Color outlineVariant = Color(0xFF444933);
  static const Color surfaceContainerHighest = Color(0xFF343539);
  static const Color surfaceVariant = Color(0xFF343539);
  static const Color surfaceContainerLow = Color(0xFF1A1B1F);
  static const Color onSurface = Color(0xFFE3E2E7);
  static const Color onPrimaryFixed = Color(0xFF161E00);
}

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        primaryContainer: AppColors.primaryContainer,
        surface: AppColors.background,
        surfaceContainer: AppColors.surfaceContainer,
        surfaceContainerHigh: AppColors.surfaceContainerHigh,
        outlineVariant: AppColors.outlineVariant,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        onPrimaryFixed: AppColors.onPrimaryFixed,
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontFamily: 'Anybody',
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
          letterSpacing: -0.5,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          color: AppColors.onSurfaceVariant,
        ),
        labelSmall: TextStyle(
          fontFamily: 'JetBrains Mono',
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }
}
