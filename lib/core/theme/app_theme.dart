import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/app_colors.dart';

/// App-wide ThemeData.
///
/// Tuned for the 5-10 audience: larger base sizes, rounder shapes,
/// brighter primary. Provides both light and dark variants so the app
/// respects the system theme (important for the bedtime-story use case).
///
/// BUG-056 fix: the Google Fonts text theme explicitly sets a
/// `fontFamilyFallback` chain that includes Noto Sans for Devanagari and
/// Kannada coverage, so Hindi and Kannada users always see real glyphs
/// even if Nunito's coverage is incomplete on their OEM font stack.
class AppTheme {
  AppTheme._();

  static const Color _darkBackground = Color(0xFF15132B);
  static const Color _darkSurface = Color(0xFF1F1B3A);
  static const Color _darkText = Color(0xFFF1EFFF);

  /// Fallback chain for languages with complex scripts. The first
  /// available font wins; Noto Sans provides Indic / CJK coverage that
  /// Nunito lacks on some Android OEM stacks.
  static const List<String> _scriptFallbacks = <String>[
    'Noto Sans',
    'Noto Sans Devanagari',
    'Noto Sans Kannada',
    'Roboto',
    'sans-serif',
  ];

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
    final baseText = GoogleFonts.nunitoTextTheme(base.textTheme);
    final withFallback = baseText.apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
      fontFamilyFallback: _scriptFallbacks,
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
      textTheme: withFallback.copyWith(
        // Slightly larger base sizes for early readers.
        titleLarge: withFallback.titleLarge?.copyWith(fontSize: 24),
        titleMedium: withFallback.titleMedium?.copyWith(fontSize: 19),
        bodyLarge: withFallback.bodyLarge?.copyWith(fontSize: 17),
        bodyMedium: withFallback.bodyMedium?.copyWith(
          color: textSecondary,
          fontSize: 15,
        ),
        labelLarge: withFallback.labelLarge?.copyWith(fontSize: 14),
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
