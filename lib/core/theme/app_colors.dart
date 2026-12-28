import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const Color primary = Color(0xFF286B55);
  static const Color blue = Color(0xFF3979D8);
  static const Color yellow = Color(0xFFF4B942);
  static const Color coral = Color(0xFFE98261);
  static const Color lightBackground = Color(0xFFF5F7F4);
  static const Color lightBackgroundSecondary = Color(0xFFE9F1EA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFE2EBE4);
  static const Color lightOnSurface = Color(0xFF18251F);
  static const Color lightOnSurfaceVariant = Color(0xFF47574D);
  static const Color lightOutline = Color(0xFF6D7D72);
  static const Color lightOutlineVariant = Color(0xFFC1CEC3);
  static const Color darkBackground = Color(0xFF101A15);
  static const Color darkSurface = Color(0xFF1B2921);
  static const Color darkSurfaceVariant = Color(0xFF35463B);
  static const Color darkOnSurface = Color(0xFFE1EDE3);
  static const Color darkOnSurfaceVariant = Color(0xFFBACCBF);
  static const Color darkOutline = Color(0xFF8DA295);
  static const Color darkOutlineVariant = Color(0xFF45574B);

  static const Color errorLight = Color(0xFFB3261E);
  static const Color errorDark = Color(0xFFFFB4AB);
  static const Color informationLight = Color(0xFF2455A1);
  static const Color informationDark = Color(0xFFA9C7FF);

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
