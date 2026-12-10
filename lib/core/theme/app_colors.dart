import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const Color primary = Color(0xFF3B82F6);
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightBackgroundSecondary = Color(0xFFEFF6FF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightOnSurface = Color(0xFF0F172A);
  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkOnSurface = Color(0xFFE5E7EB);

  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFF047857);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFB45309);
  static const Color warningDark = Color(0xFFFBBF24);

  static const Color priorityLow = Color(0xFF60A5FA);
  static const Color priorityMedium = warning;
  static const Color priorityHigh = Color(0xFFFB7185);
  static const Color priorityUrgent = Color(0xFFF43F5E);

  static const List<Color> onboardingWelcomeGradient = [
    Color(0xFF0369A1),
    Color(0xFF1D4ED8),
  ];
  static const List<Color> onboardingOrganizeGradient = [
    Color(0xFF0F766E),
    Color(0xFF0E7490),
  ];
  static const List<Color> onboardingInsightsGradient = [
    Color(0xFFC2410C),
    Color(0xFFB45309),
  ];
}
