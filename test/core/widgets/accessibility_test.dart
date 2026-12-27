import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/core/widgets/animated_nav_item.dart';
import 'package:nuvora/core/widgets/app_icon_action_button.dart';
import 'package:nuvora/core/widgets/app_navigation_bar.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

double _contrastRatio(Color first, Color second) {
  final luminances = [first.computeLuminance(), second.computeLuminance()]
    ..sort((a, b) => b.compareTo(a));
  return (luminances.first + 0.05) / (luminances.last + 0.05);
}

void main() {
  test('theme body, label, and hint colors meet normal-text contrast', () {
    for (final accent in AccentColorPreference.values) {
      for (final brightness in Brightness.values) {
        final theme = brightness == Brightness.light
            ? AppTheme.light(seedColor: Color(accent.seedColorValue))
            : AppTheme.dark(seedColor: Color(accent.seedColorValue));
        final surface = theme.colorScheme.surface;

        for (final color in [
          theme.textTheme.bodySmall!.color!,
          theme.textTheme.labelSmall!.color!,
          theme.inputDecorationTheme.hintStyle!.color!,
        ]) {
          expect(
            _contrastRatio(color, surface),
            greaterThanOrEqualTo(4.5),
            reason: '${accent.name} in ${brightness.name} mode',
          );
        }
      }
    }
  });

  testWidgets(
    'icon and navigation controls stay labeled and reachable with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final semanticsHandle = tester.ensureSemantics();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: Scaffold(
                body: Center(
                  child: AppIconActionButton(
                    icon: Icons.archive_outlined,
                    label: 'Archive note Project plan',
                    onPressed: () {},
                  ),
                ),
                bottomNavigationBar: AppNavigationBar(
                  selectedIndex: 1,
                  onDestinationSelected: (_) {},
                  destinations: const [
                    AppNavigationDestination(
                      icon: Icons.home_outlined,
                      label: 'Home',
                    ),
                    AppNavigationDestination(
                      icon: Icons.check_circle_outline,
                      label: 'Tasks',
                    ),
                    AppNavigationDestination(
                      icon: Icons.note_outlined,
                      label: 'Notes',
                    ),
                    AppNavigationDestination(
                      icon: Icons.insights_outlined,
                      label: 'Stats',
                    ),
                    AppNavigationDestination(
                      icon: Icons.calendar_month_outlined,
                      label: 'Plan',
                    ),
                    AppNavigationDestination(
                      icon: Icons.settings_outlined,
                      label: 'Settings',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final actionData = tester
          .getSemantics(find.bySemanticsLabel('Archive note Project plan'))
          .getSemanticsData();
      expect(actionData.label, 'Archive note Project plan');
      expect(actionData.flagsCollection.isButton, isTrue);
      expect(actionData.hasAction(ui.SemanticsAction.tap), isTrue);
      expect(
        tester.getSize(find.byType(IconButton)).width,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byType(IconButton)).height,
        greaterThanOrEqualTo(48),
      );

      final selectedData = tester
          .getSemantics(find.byType(AnimatedNavItem).at(1))
          .getSemanticsData();
      expect(selectedData.label, 'Tasks');
      expect(selectedData.flagsCollection.isSelected, ui.Tristate.isTrue);
      expect(selectedData.flagsCollection.isButton, isTrue);
      expect(selectedData.hasAction(ui.SemanticsAction.tap), isTrue);
      expect(
        tester.getSize(find.byType(AnimatedNavItem).first).width,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(
        find.byKey(const ValueKey('navigation-destination-more')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semanticsHandle.dispose();
    },
  );
}
