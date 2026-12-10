import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/navigation/main_shell.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/theme/app_theme.dart';
import 'package:nuvora/features/notes/application/controllers/note_provider.dart';
import 'package:nuvora/features/reminders/application/controllers/reminder_provider.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';
import 'package:nuvora/features/tasks/application/controllers/task_provider.dart';
import 'package:nuvora/main.dart';
import 'package:nuvora/services/permission_service.dart';

class _MemorySettingsRepository implements SettingsRepository {
  UserSettings settings = const UserSettings();

  @override
  Future<UserSettings> getSettings() async => settings;

  @override
  Future<void> saveSettings(UserSettings value) async {
    settings = value;
  }
}

void main() {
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

  testWidgets('applies the persisted preference as MaterialApp theme mode', (
    tester,
  ) async {
    final settingsRepository = _MemorySettingsRepository();
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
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
    }

    MaterialApp app() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp).first);
    Brightness appBrightness() =>
        Theme.of(tester.element(find.byType(AppShell))).brightness;

    expect(app().themeMode, ThemeMode.system);
    expect(
      app().theme!.colorScheme.primary,
      buildAppTheme().colorScheme.primary,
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
