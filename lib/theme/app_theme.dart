import 'package:flutter/material.dart';

import 'app_colors.dart';

/// DragHub's single, light-only visual theme, aligned with the Stitch tokens.
class AppTheme {
  AppTheme._();

  static const String bodyFont = 'Inter';
  static const String displayFont = 'Space Grotesk';

  static ThemeData get light {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
          primary: AppColors.primary,
          secondary: AppColors.technical,
          surface: AppColors.surface,
          error: const Color(0xFFBA1A1A),
        ).copyWith(
          onPrimary: AppColors.surface,
          onSurface: AppColors.textPrimary,
          outline: AppColors.border,
        );

    final baseTextTheme = ThemeData.light().textTheme.apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
      fontFamily: bodyFont,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: AppColors.primary,
      fontFamily: bodyFont,
      textTheme: baseTextTheme.copyWith(
        displayLarge: baseTextTheme.displayLarge?.copyWith(
          fontFamily: displayFont,
          fontSize: 36,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.08,
          height: 44 / 36,
        ),
        headlineLarge: baseTextTheme.headlineLarge?.copyWith(
          fontFamily: displayFont,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.48,
          height: 32 / 24,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontFamily: displayFont,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          height: 28 / 20,
        ),
        headlineSmall: baseTextTheme.headlineSmall?.copyWith(
          fontFamily: displayFont,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          height: 24 / 16,
        ),
        bodyLarge: baseTextTheme.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          fontSize: 14,
          height: 20 / 14,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          fontSize: 12,
          height: 16 / 12,
        ),
        labelLarge: baseTextTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          foregroundColor: AppColors.surface,
          backgroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          elevation: 0,
        ),
      ),
      dividerColor: AppColors.border,
      visualDensity: VisualDensity.standard,
    );
  }
}
