import 'package:flutter/material.dart';
import 'package:nuvora/core/theme/app_design_system.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData light({Color? seedColor}) {
    final scheme = _scheme(Brightness.light, seedColor);

    return _buildTheme(
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.lightBackground,
      surfaceColor: AppColors.lightSurface,
      onSurfaceColor: AppColors.lightOnSurface,
    );
  }

  static ThemeData dark({Color? seedColor}) {
    final scheme = _scheme(Brightness.dark, seedColor);

    return _buildTheme(
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      surfaceColor: AppColors.darkSurface,
      onSurfaceColor: AppColors.darkOnSurface,
    );
  }

  static ColorScheme _scheme(Brightness brightness, Color? seedColor) {
    final dark = brightness == Brightness.dark;
    final accent = ColorScheme.fromSeed(
      seedColor: seedColor ?? AppColors.primary,
      brightness: brightness,
    );
    final information = ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      brightness: brightness,
    );
    final warmAccent = ColorScheme.fromSeed(
      seedColor: AppColors.coral,
      brightness: brightness,
    );
    final surface = dark ? AppColors.darkSurface : AppColors.lightSurface;
    final surfaceVariant = dark
        ? AppColors.darkSurfaceVariant
        : AppColors.lightSurfaceVariant;
    return accent.copyWith(
      primary: !dark && seedColor == null ? AppColors.primary : accent.primary,
      secondary: information.primary,
      onSecondary: information.onPrimary,
      secondaryContainer: information.primaryContainer,
      onSecondaryContainer: information.onPrimaryContainer,
      tertiary: warmAccent.primary,
      onTertiary: warmAccent.onPrimary,
      tertiaryContainer: warmAccent.primaryContainer,
      onTertiaryContainer: warmAccent.onPrimaryContainer,
      surface: surface,
      onSurface: dark ? AppColors.darkOnSurface : AppColors.lightOnSurface,
      onSurfaceVariant: dark
          ? AppColors.darkOnSurfaceVariant
          : AppColors.lightOnSurfaceVariant,
      surfaceContainerLowest: dark ? AppColors.darkBackground : surface,
      surfaceContainerLow: Color.lerp(surface, surfaceVariant, 0.15),
      surfaceContainer: Color.lerp(surface, surfaceVariant, 0.3),
      surfaceContainerHigh: Color.lerp(surface, surfaceVariant, 0.55),
      surfaceContainerHighest: surfaceVariant,
      outline: dark ? AppColors.darkOutline : AppColors.lightOutline,
      outlineVariant: dark
          ? AppColors.darkOutlineVariant
          : AppColors.lightOutlineVariant,
      error: dark ? AppColors.errorDark : AppColors.errorLight,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBackgroundColor,
    required Color surfaceColor,
    required Color onSurfaceColor,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: [
        colorScheme.brightness == Brightness.dark
            ? AppSemanticColors.dark
            : AppSemanticColors.light,
      ],
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      canvasColor: scaffoldBackgroundColor,
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant.withValues(alpha: 0.65),
        space: 1,
        thickness: AppBorder.thin,
      ),
      iconTheme: IconThemeData(
        color: onSurfaceColor.withValues(alpha: AppOpacity.secondary),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: onSurfaceColor,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppTypography.themeHeadlineMedium.copyWith(
          color: onSurfaceColor,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceColor,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.mainCard),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: colorScheme.shadow.withValues(
          alpha: colorScheme.brightness == Brightness.dark ? 0.02 : 0.06,
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.brightness == Brightness.dark
            ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.38)
            : colorScheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.lg,
        ),
        hintStyle: AppTypography.themeBody.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: BorderSide(
            color: colorScheme.primary,
            width: AppBorder.focused,
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: AppElevation.none,
          minimumSize: const Size(0, AppDimensions.buttonMinHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.lg,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: AppTypography.themeBody,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, AppDimensions.buttonMinHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.lg,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: AppTypography.themeBody,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppDimensions.buttonMinHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.lg,
          ),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: AppTypography.themeBody,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          textStyle: AppTypography.themeBody,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 1,
        highlightElevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xxl),
        ),
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primary.withValues(alpha: 0.12),
      ),
      textTheme: TextTheme(
        headlineLarge: AppTypography.themeHeadlineLarge.copyWith(
          color: onSurfaceColor,
        ),
        headlineMedium: AppTypography.themeHeadlineMedium.copyWith(
          color: onSurfaceColor,
        ),
        bodyLarge: AppTypography.themeBody.copyWith(color: onSurfaceColor),
        bodyMedium: AppTypography.themeBody.copyWith(color: onSurfaceColor),
        bodySmall: AppTypography.themeCaption.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        labelLarge: AppTypography.labelLarge.copyWith(
          color: colorScheme.onSurface,
        ),
        labelMedium: AppTypography.labelMedium.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        labelSmall: AppTypography.labelSmall.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

ThemeData buildAppTheme({Color? seedColor}) =>
    AppTheme.light(seedColor: seedColor);

ThemeData buildDarkAppTheme({Color? seedColor}) =>
    AppTheme.dark(seedColor: seedColor);
