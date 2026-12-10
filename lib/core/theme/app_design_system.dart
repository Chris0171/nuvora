import 'package:flutter/material.dart';
import 'package:nuvora/core/theme/app_colors.dart';

export 'app_colors.dart';
export 'app_radius.dart';
export 'app_spacing.dart';
export 'app_typography.dart';

class AppElevation {
  const AppElevation._();

  static const double none = 0.0;
  static const double xs = 1.0;
  static const double sm = 2.0;
  static const double md = 4.0;
  static const double lg = 8.0;
  static const double xl = 12.0;
}

extension AppThemeColors on BuildContext {
  Color get appPrimary => Theme.of(this).colorScheme.primary;
  Color get appPrimaryContainer => Theme.of(this).colorScheme.primaryContainer;
  Color get appBackground => Theme.of(this).scaffoldBackgroundColor;
  Color get appSurface => Theme.of(this).colorScheme.surface;
  Color get appSurfaceSecondary =>
      Theme.of(this).colorScheme.surfaceContainerHighest;
  Color get appBorder => Theme.of(this).colorScheme.outlineVariant;
  Color get appTextPrimary => Theme.of(this).colorScheme.onSurface;
  Color get appTextSecondary => Theme.of(this).colorScheme.onSurfaceVariant;
  Color get appTextTertiary => Theme.of(this).colorScheme.onSurfaceVariant;
  Color get appDisabled =>
      Theme.of(this).colorScheme.onSurface.withValues(alpha: 0.38);
  Color get appDisabledBackground =>
      Theme.of(this).colorScheme.surfaceContainerHighest;
  Color get appError => Theme.of(this).colorScheme.error;
  Color get appSuccess => Theme.of(this).brightness == Brightness.dark
      ? AppColors.success
      : AppColors.successLight;
  Color get appWarning => Theme.of(this).brightness == Brightness.dark
      ? AppColors.warningDark
      : AppColors.warningLight;
}
