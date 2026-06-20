import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/app_colors.dart';

/// App-wide ThemeData.
///
/// Uses Google Fonts (Nunito) for a friendly, child-appropriate look.
/// Provides both light and dark variants so the app respects the system
/// theme (important for the bedtime-story use case).
class AppTheme {
  AppTheme._();

  static const Color _darkBackground = Color(0xFF15132B);
  static const Color _darkSurface = Color(0xFF1F1B3A);
  static const Color _darkText = Color(0xFFF1EFFF);

  static ThemeData get light => _buildTheme(
        baseBackground: AppColors.background,
        surface: AppColors.cardSurface,
        textPrimary: AppColors.textPrimary,
        textSecondary: AppColors.textSecondary,
        brightness: Brightness.light,
      );

  static ThemeData get dark => _buildTheme(
        baseBackground: _darkBackground,
        surface: _darkSurface,
        textPrimary: _darkText,
        textSecondary: const Color(0xFFB6B0D8),
        brightness: Brightness.dark,
      );

  static ThemeData _buildTheme({
    required Color baseBackground,
    required Color surface,
    required Color textPrimary,
    required Color textSecondary,
    required Brightness brightness,
  }) {
    final base = ThemeData(
      brightness: brightness,
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: brightness,
      ),
    );
    final textTheme = GoogleFonts.nunitoTextTheme(base.textTheme).apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );

    return base.copyWith(
      scaffoldBackgroundColor: baseBackground,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: surface,
        error: AppColors.error,
        onSurface: textPrimary,
      ),
      textTheme: textTheme.copyWith(
        bodyMedium: textTheme.bodyMedium?.copyWith(color: textSecondary),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: textPrimary,
        centerTitle: true,
      ),
    );
  }
}