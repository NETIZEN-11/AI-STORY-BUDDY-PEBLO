import 'package:flutter/material.dart';

/// Centralized brand colors for the Peblo Story Buddy app.
///
/// Keeping these in one place keeps widgets thin and makes
/// theming/dark mode trivial to add later.
class AppColors {
  AppColors._();

  // Brand palette
  static const Color primary = Color(0xFF6C63FF);   // Purple
  static const Color secondary = Color(0xFFFFD93D); // Sunny yellow
  static const Color accent = Color(0xFF4ECDC4);    // Teal
  static const Color background = Color(0xFFF7F8FF); // Soft lavender bg

  // Semantic
  static const Color success = Color(0xFF4CD964);
  static const Color error = Color(0xFFFF5C5C);
  static const Color textPrimary = Color(0xFF1F1B3A);
  static const Color textSecondary = Color(0xFF6E6A8A);
  static const Color cardSurface = Colors.white;

  // Child-friendly accent palette
  static const Color softPink = Color(0xFFFF8FA3);
  static const Color mintGreen = Color(0xFF8BC34A);
  static const Color sunnyYellow = Color(0xFFFFD93D);

  // Dark variants
  static const Color darkBackground = Color(0xFF15132B);
  static const Color darkSurface = Color(0xFF1F1B3A);
  static const Color darkTextPrimary = Color(0xFFF1EFFF);
  static const Color darkTextSecondary = Color(0xFFB6B0D8);

  // Gradients
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFF7F8FF),
      Color(0xFFE9E6FF),
      Color(0xFFFFF6D6),
    ],
  );

  static const LinearGradient darkBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF15132B),
      Color(0xFF241D52),
      Color(0xFF2B2360),
    ],
  );

  static const LinearGradient primaryButtonGradient = LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF8B7CFF)],
  );

  static const LinearGradient storyCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white, Color(0xFFFFFDF5)],
  );

  static const LinearGradient darkStoryCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1F1B3A), Color(0xFF2A2455)],
  );
}