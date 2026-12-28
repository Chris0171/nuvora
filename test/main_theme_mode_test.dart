import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';
import 'package:nuvora/core/navigation/main_shell.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_provider.dart';
import 'package:nuvora/features/insights/domain/entities/insights_snapshot.dart';
import 'package:nuvora/features/insights/domain/repositories/insights_snapshot_repository.dart';
import 'package:nuvora/features/notes/application/controllers/note_controller.dart';
import 'package:nuvora/features/onboarding/application/onboarding_recovery_provider.dart';
import 'package:nuvora/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/application/src/backup_restore_orchestrator.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';
import 'package:nuvora/features/settings/presentation/screens/settings_screen.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/features/tasks/application/controllers/category_provider.dart';
import 'package:nuvora/main.dart';
import 'package:nuvora/services/permission_service.dart';

import 'support/noop_insights_snapshot_controller.dart';
import 'support/empty_note_repository.dart';

class _MemorySettingsRepository implements SettingsRepository {
  UserSettings settings = const UserSettings();

  @override
  Future<UserSettings> getSettings() async => settings;

  @override
  Future<void> saveSettings(UserSettings value) async {
    settings = value;
  }
}

class _EmptyInsightsRepository extends Fake
    implements InsightsSnapshotRepository {
  @override
  Future<List<InsightsSnapshot>> getHistory({
    String? fromPeriodDate,
    String? toPeriodDate,
  }) async => [];
}

double _contrastRatio(Color first, Color second) {
  final luminances = [first.computeLuminance(), second.computeLuminance()]
    ..sort((a, b) => b.compareTo(a));
  return (luminances.first + 0.05) / (luminances.last + 0.05);
}

void main() {
  for (final theme in [ThemePreference.light, ThemePreference.dark]) {
    testWidgets(
      'language changes immediately and survives app restart: $theme',
      (tester) async {
        final repository = _MemorySettingsRepository()
          ..settings = UserSettings(
            language: 'es',
            hasCompletedOnboarding: true,
            themePreference: theme,
            accentColor: AccentColorPreference.violet,
          );
        ProviderContainer createContainer() => ProviderContainer(
          overrides: [
            settingsRepositoryProvider.overrideWithValue(repository),
            noteControllerProvider.overrideWithValue(
              NoteController(repository: EmptyNoteRepository()),
            ),
            insightsSnapshotControllerProvider.overrideWithValue(
              NoopInsightsSnapshotController(),
            ),
            insightsSnapshotRepositoryProvider.overrideWithValue(
              _EmptyInsightsRepository(),
            ),
            notificationPermissionProvider.overrideWith(
              (ref) => Completer<NotificationPermissionStatus>().future,
            ),
            tasksProvider.overrideWith((ref) async => []),
            activeTasksProvider.overrideWith((ref) async => []),
            archivedTasksProvider.overrideWith((ref) async => []),
            notesProvider.overrideWith((ref) async => []),
            remindersProvider.overrideWith((ref) async => []),
            categoriesProvider.overrideWith((ref) async => []),
          ],
        );
        final first = createContainer();
        await first.read(userSettingsProvider.future);
        await tester.pumpWidget(
          UncontrolledProviderScope(container: first, child: const MyApp()),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
          const Locale('es'),
        );
        await tester.tap(
          find.byKey(const ValueKey('navigation-destination-more')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('more-destination-5')));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(SettingsScreen),
            matching: find.text('Ajustes'),
          ),
          findsOneWidget,
        );
        final selector = find.byKey(const ValueKey('settings-language'));
        await tester.ensureVisible(selector);
        await tester.pumpAndSettle();
        expect(find.text('Idioma'), findsOneWidget);
        expect(
          MaterialLocalizations.of(tester.element(selector)).backButtonTooltip,
          'Atrás',
        );
        await tester.tap(selector);
        await tester.pumpAndSettle();
        await tester.tap(find.text('English').last);
        await tester.pumpAndSettle();
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
          const Locale('en'),
        );
        expect(find.text('Settings'), findsWidgets);
        expect(find.text('Language'), findsOneWidget);
        expect(
          MaterialLocalizations.of(tester.element(selector)).backButtonTooltip,
          'Back',
        );
        expect(repository.settings.language, 'en');
        expect(repository.settings.themePreference, theme);
        expect(repository.settings.accentColor, AccentColorPreference.violet);
        await tester.ensureVisible(selector);
        await tester.pumpAndSettle();
        await tester.tap(selector);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Español').last);
        await tester.pumpAndSettle();
        expect(find.text('Idioma'), findsOneWidget);
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
          const Locale('es'),
        );
        await tester.ensureVisible(selector);
        await tester.pumpAndSettle();
        await tester.tap(selector);
        await tester.pumpAndSettle();
        await tester.tap(find.text('English').last);
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox.shrink());
        first.dispose();

        final reopened = createContainer();
        await reopened.read(userSettingsProvider.future);
        await tester.pumpWidget(
          UncontrolledProviderScope(container: reopened, child: const MyApp()),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
          const Locale('en'),
        );
        expect(
          reopened.read(userSettingsProvider).valueOrNull?.themePreference,
          theme,
        );
        await tester.pumpWidget(const SizedBox.shrink());
        reopened.dispose();
      },
    );
  }

  for (final (status, message) in [
    (BackupRestoreStatus.complete, 'Data restored successfully.'),
    (
      BackupRestoreStatus.pending,
      'Data restored. Notification synchronization is pending; another restore is blocked until verified.',
    ),
  ]) {
    testWidgets('restore result remains visible after app rebuild: $status', (
      tester,
    ) async {
      final settingsRepository = _MemorySettingsRepository();
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settingsRepository),
          onboardingRecoveryProvider.overrideWith(
            (ref) async =>
                const OnboardingRecovery(stage: OnboardingStage.notStarted),
          ),
          notificationPermissionProvider.overrideWith(
            (ref) => Completer<NotificationPermissionStatus>().future,
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(userSettingsProvider.future);
      await container.read(onboardingRecoveryProvider.future);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: const MyApp()),
      );
      await tester.pump();
      container.read(restoreInProgressProvider.notifier).state = true;
      await tester.pump();
      expect(find.bySemanticsLabel('Restoring data'), findsOneWidget);
      container.read(restoreRevisionProvider.notifier).state++;
      container.read(restoreInProgressProvider.notifier).state = false;
      container.read(restoreResultProvider.notifier).state =
          BackupRestoreResult(status);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.text(message), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('restore result uses the selected Spanish locale', (
    tester,
  ) async {
    final settingsRepository = _MemorySettingsRepository()
      ..settings = const UserSettings(language: 'es');
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
        onboardingRecoveryProvider.overrideWith(
          (ref) async =>
              const OnboardingRecovery(stage: OnboardingStage.notStarted),
        ),
        notificationPermissionProvider.overrideWith(
          (ref) => Completer<NotificationPermissionStatus>().future,
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(userSettingsProvider.future);
    await container.read(onboardingRecoveryProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pump();
    container.read(restoreResultProvider.notifier).state =
        const BackupRestoreResult(BackupRestoreStatus.complete);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Datos restaurados correctamente.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('builds Material 3 light and dark themes from shared tokens', () {
    const accent = Color(0xFF14B8A6);
    final light = AppTheme.light(seedColor: accent);
    final dark = AppTheme.dark(seedColor: accent);

    expect(light.useMaterial3, isTrue);
    expect(dark.useMaterial3, isTrue);
    expect(light.colorScheme.brightness, Brightness.light);
    expect(dark.colorScheme.brightness, Brightness.dark);
    expect(
      light.colorScheme.primary,
      ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.light,
      ).primary,
    );
    expect(
      dark.colorScheme.primary,
      ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
      ).primary,
    );
    expect(light.scaffoldBackgroundColor, AppColors.lightBackground);
    expect(dark.scaffoldBackgroundColor, AppColors.darkBackground);
    expect(
      light.inputDecorationTheme.contentPadding,
      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
    );
    expect(light.appBarTheme.titleTextStyle?.fontSize, 24);
    expect(light.textTheme.headlineLarge?.fontSize, 30);
  });

  test('accent foregrounds remain readable in both theme brightnesses', () {
    for (final accent in AccentColorPreference.values) {
      for (final brightness in [Brightness.light, Brightness.dark]) {
        final scheme = ColorScheme.fromSeed(
          seedColor: Color(accent.seedColorValue),
          brightness: brightness,
        );
        expect(
          _contrastRatio(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(4.5),
          reason: '${accent.name} in ${brightness.name} mode',
        );
      }
    }

    for (final gradient in [
      AppColors.onboardingWelcomeGradient,
      AppColors.onboardingOrganizeGradient,
      AppColors.onboardingInsightsGradient,
    ]) {
      for (final color in gradient) {
        expect(_contrastRatio(Colors.white, color), greaterThanOrEqualTo(4.5));
      }
    }
  });

  testWidgets('semantic foreground colors contrast with themed surfaces', (
    tester,
  ) async {
    Future<List<Color>> colorsFor(ThemeMode themeMode) async {
      late List<Color> colors;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          home: Builder(
            builder: (context) {
              colors = [
                context.appError,
                context.appSuccess,
                context.appWarning,
                Theme.of(context).colorScheme.surface,
              ];
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      return colors;
    }

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      final colors = await colorsFor(themeMode);
      for (final foreground in colors.take(3)) {
        expect(
          _contrastRatio(foreground, colors.last),
          greaterThanOrEqualTo(4.5),
          reason: 'semantic foreground in ${themeMode.name} mode',
        );
      }
    }
  });

  testWidgets('onboarding background follows Light and Dark themes', (
    tester,
  ) async {
    Future<List<Color>> backgroundFor(ThemeMode themeMode) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          home: OnboardingScreen(onComplete: () {}, onSkip: () {}),
        ),
      );
      await tester.pumpAndSettle();
      final background = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey('onboarding-background')),
      );
      final decoration = background.decoration as BoxDecoration;
      return (decoration.gradient! as LinearGradient).colors;
    }

    expect(await backgroundFor(ThemeMode.light), [
      AppColors.lightBackground,
      AppColors.lightBackgroundSecondary,
    ]);
    expect(await backgroundFor(ThemeMode.dark), [
      AppColors.darkBackground,
      AppColors.darkSurface,
    ]);
  });

  testWidgets('applies the persisted preference as MaterialApp theme mode', (
    tester,
  ) async {
    final settingsRepository = _MemorySettingsRepository();
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
        noteControllerProvider.overrideWithValue(
          NoteController(repository: EmptyNoteRepository()),
        ),
        insightsSnapshotControllerProvider.overrideWithValue(
          NoopInsightsSnapshotController(),
        ),
        notificationPermissionProvider.overrideWith(
          (ref) => Completer<NotificationPermissionStatus>().future,
        ),
        tasksProvider.overrideWith((ref) async => []),
        notesProvider.overrideWith((ref) async => []),
        remindersProvider.overrideWith((ref) async => []),
      ],
    );
    addTearDown(container.dispose);
    await container.read(userSettingsProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await tester.pump();
    if (find.text('Welcome to Nuvora').evaluate().isNotEmpty) {
      await tester.tap(find.text('Skip'));
      for (var index = 0; index < 10; index++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      await tester.tap(find.text('Skip for now'));
      for (var index = 0; index < 10; index++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      await tester.ensureVisible(find.text('Skip reminder'));
      await tester.tap(find.text('Skip reminder'));
      for (var index = 0; index < 10; index++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
    }

    MaterialApp app() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp).first);
    Brightness appBrightness() =>
        Theme.of(tester.element(find.byType(AppShell))).brightness;

    expect(app().themeMode, ThemeMode.system);
    expect(
      app().theme!.colorScheme.primary,
      buildAppTheme(
        seedColor: Color(
          settingsRepository.settings.accentColor.seedColorValue,
        ),
      ).colorScheme.primary,
    );

    for (final accent in AccentColorPreference.values) {
      await container
          .read(settingsControllerProvider.notifier)
          .updateSettings(accentColor: accent);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final seed = Color(accent.seedColorValue);
      expect(
        app().theme!.colorScheme.primary,
        buildAppTheme(seedColor: seed).colorScheme.primary,
      );
      expect(
        app().darkTheme!.colorScheme.primary,
        buildDarkAppTheme(seedColor: seed).colorScheme.primary,
      );
    }

    await container
        .read(settingsControllerProvider.notifier)
        .updateSettings(themePreference: ThemePreference.dark);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(app().themeMode, ThemeMode.dark);
    expect(appBrightness(), Brightness.dark);

    await container
        .read(settingsControllerProvider.notifier)
        .updateSettings(themePreference: ThemePreference.light);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(app().themeMode, ThemeMode.light);
    expect(appBrightness(), Brightness.light);

    await container
        .read(settingsControllerProvider.notifier)
        .updateSettings(themePreference: ThemePreference.system);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(app().themeMode, ThemeMode.system);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(appBrightness(), Brightness.dark);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(appBrightness(), Brightness.light);
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });
}
