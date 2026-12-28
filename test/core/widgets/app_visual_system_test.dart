import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';

double _contrast(Color first, Color second) {
  final values = [first.computeLuminance(), second.computeLuminance()]..sort();
  return (values.last + 0.05) / (values.first + 0.05);
}

void main() {
  test(
    'theme colors stay legible and semantic roles survive accent changes',
    () {
      for (final brightness in Brightness.values) {
        ThemeData theme(Color? seed) => brightness == Brightness.light
            ? AppTheme.light(seedColor: seed)
            : AppTheme.dark(seedColor: seed);
        final baseline = theme(null);
        for (final seed in [
          null,
          for (final accent in AccentColorPreference.values)
            Color(accent.seedColorValue),
        ]) {
          final current = theme(seed);
          final scheme = current.colorScheme;
          final semantic = current.extension<AppSemanticColors>()!;
          expect(scheme.surface, current.cardTheme.color);
          expect(scheme.surface, isNot(current.scaffoldBackgroundColor));
          expect(scheme.secondary, baseline.colorScheme.secondary);
          expect(scheme.tertiary, baseline.colorScheme.tertiary);
          expect(scheme.error, baseline.colorScheme.error);
          expect(
            semantic.success,
            baseline.extension<AppSemanticColors>()!.success,
          );
          expect(
            semantic.warning,
            baseline.extension<AppSemanticColors>()!.warning,
          );
          expect(
            semantic.information,
            baseline.extension<AppSemanticColors>()!.information,
          );
          for (final (foreground, background) in [
            (scheme.onPrimary, scheme.primary),
            (scheme.onSecondary, scheme.secondary),
            (scheme.onTertiary, scheme.tertiary),
            (scheme.onError, scheme.error),
            (scheme.onSurface, scheme.surface),
            (scheme.onSurface, current.scaffoldBackgroundColor),
            (scheme.onSurfaceVariant, scheme.surface),
            (scheme.onSurfaceVariant, scheme.surfaceContainerHighest),
            (scheme.error, scheme.surface),
            (semantic.success, scheme.surface),
            (semantic.warning, scheme.surface),
            (semantic.information, scheme.surface),
          ]) {
            expect(
              _contrast(foreground, background),
              greaterThanOrEqualTo(4.5),
              reason: '$brightness, seed $seed: $foreground on $background',
            );
          }
        }
      }
      expect(AppTheme.light().colorScheme.primary, AppColors.primary);
    },
  );

  test('shared theme uses visual tokens without fixed text heights', () {
    final theme = AppTheme.light();
    final card = theme.cardTheme.shape! as RoundedRectangleBorder;
    expect(card.borderRadius, BorderRadius.circular(AppRadius.mainCard));
    final dialog = theme.dialogTheme.shape! as RoundedRectangleBorder;
    expect(dialog.borderRadius, BorderRadius.circular(AppRadius.dialog));
    final field =
        theme.inputDecorationTheme.focusedBorder! as OutlineInputBorder;
    expect(field.borderRadius, BorderRadius.circular(AppRadius.field));
    expect(field.borderSide.width, AppBorder.focused);
    expect(theme.inputDecorationTheme.constraints, isNull);
    expect(AppTypography.sectionTitle.fontSize, inInclusiveRange(21, 24));
    expect(AppTypography.cardTitle.fontSize, inInclusiveRange(17, 20));
    expect(AppTypography.primaryText.fontSize, inInclusiveRange(15, 16));
    expect(AppTypography.secondaryText.fontSize, inInclusiveRange(13, 14));
    expect(AppSpacing.xxlPlus, 40);
  });

  test('window classes respond to available width at every boundary', () {
    for (final (width, expected) in [
      (359.0, AppWindowSize.compact),
      (360.0, AppWindowSize.mobile),
      (599.0, AppWindowSize.mobile),
      (600.0, AppWindowSize.intermediate),
      (839.0, AppWindowSize.intermediate),
      (840.0, AppWindowSize.wideTablet),
      (1199.0, AppWindowSize.wideTablet),
      (1200.0, AppWindowSize.desktop),
    ]) {
      expect(AppResponsive.windowSizeForWidth(width), expected);
    }
    expect(AppResponsive.columnsForWidth(599), 1);
    expect(AppResponsive.columnsForWidth(600), 2);
    expect(AppResponsive.columnsForWidth(1200), 3);
    expect(AppResponsive.isLandscape(const Size(800, 400)), isTrue);
    expect(AppResponsive.isLandscape(const Size(400, 800)), isFalse);
    expect(AppResponsive.shouldUseNavigationRail(839), isFalse);
    expect(AppResponsive.shouldUseNavigationRail(840), isTrue);
  });

  testWidgets('large system text and reduced motion remain supported', (
    tester,
  ) async {
    late Duration duration;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: const MediaQueryData(
            textScaler: TextScaler.linear(2),
            disableAnimations: true,
          ),
          child: Builder(
            builder: (context) {
              duration = AppMotion.resolvedDuration(
                context,
                AppMotion.duration,
              );
              return Scaffold(
                body: SingleChildScrollView(
                  child: Text(
                    'Accessible content',
                    style: AppTypography.primaryText,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    expect(duration, Duration.zero);
    expect(
      tester.getSize(find.text('Accessible content')).height,
      greaterThan(30),
    );
    expect(tester.takeException(), isNull);
  });
}
