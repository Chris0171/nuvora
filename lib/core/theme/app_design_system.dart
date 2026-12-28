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
  static const double surface = none;
  static const double card = sm;
  static const double elevated = md;
  static const double floating = lg;
}

class AppDimensions {
  const AppDimensions._();

  static const double minimumTouchTarget = 48;
  static const double buttonMinHeight = minimumTouchTarget;
  static const double fieldMinHeight = 56;
  static const double iconSmall = 18;
  static const double iconMedium = 24;
  static const double iconLarge = 32;
}

class AppBorder {
  const AppBorder._();

  static const double thin = 1;
  static const double focused = 1.5;
}

class AppOpacity {
  const AppOpacity._();

  static const double secondary = 0.78;
  static const double disabled = 0.38;
  static const double stateLayer = 0.08;
  static const double scrim = 0.32;
}

@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.warning,
    required this.information,
  });

  static const light = AppSemanticColors(
    success: AppColors.successLight,
    warning: AppColors.warningLight,
    information: AppColors.informationLight,
  );
  static const dark = AppSemanticColors(
    success: AppColors.success,
    warning: AppColors.warningDark,
    information: AppColors.informationDark,
  );

  final Color success;
  final Color warning;
  final Color information;

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? warning,
    Color? information,
  }) => AppSemanticColors(
    success: success ?? this.success,
    warning: warning ?? this.warning,
    information: information ?? this.information,
  );

  @override
  AppSemanticColors lerp(covariant AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      information: Color.lerp(information, other.information, t)!,
    );
  }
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
  Color get appDisabled => Theme.of(
    this,
  ).colorScheme.onSurface.withValues(alpha: AppOpacity.disabled);
  Color get appDisabledBackground =>
      Theme.of(this).colorScheme.surfaceContainerHighest;
  Color get appError => Theme.of(this).colorScheme.error;
  AppSemanticColors get _semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppSemanticColors.dark
          : AppSemanticColors.light);
  Color get appSuccess => _semanticColors.success;
  Color get appWarning => _semanticColors.warning;
  Color get appInformation => _semanticColors.information;
}
