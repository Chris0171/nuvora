import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';

class _MemorySettingsRepository implements SettingsRepository {
  _MemorySettingsRepository(this.settings);

  UserSettings settings;
  Object? loadError;
  Object? saveError;
  Completer<UserSettings>? loadCompleter;
  Completer<void>? saveCompleter;
  int writes = 0;

  @override
  Future<UserSettings> getSettings() {
    if (loadCompleter != null) return loadCompleter!.future;
    return _loadSettings();
  }

  Future<UserSettings> _loadSettings() async {
    if (loadError != null) throw loadError!;
    return settings;
  }

  @override
  Future<void> saveSettings(UserSettings value) async {
    writes++;
    if (saveCompleter != null) await saveCompleter!.future;
    if (saveError != null) throw saveError!;
    settings = value;
  }
}

void main() {
  test(
    'completion starts the first week once and preserves dismissals',
    () async {
      final repository = _MemorySettingsRepository(
        UserSettings(
          userGoal: UserGoalSelection(goal: UserGoal.manageReminders),
          notificationsEnabled: false,
        ),
      );
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await container.read(userSettingsProvider.future);
      final controller = container.read(settingsControllerProvider.notifier);
      await controller.completeOnboarding(now: DateTime(2025, 3, 10, 23, 30));
      expect(repository.settings.hasCompletedOnboarding, isTrue);
      expect(repository.settings.firstWeekStartDate, DateTime.utc(2025, 3, 10));
      expect(repository.settings.userGoal?.goal, UserGoal.manageReminders);
      await controller.dismissFirstWeekSuggestion(
        FirstWeekSuggestion.reminders,
      );
      await controller.dismissFirstWeekSuggestion(
        FirstWeekSuggestion.reminders,
      );
      await controller.completeOnboarding(now: DateTime(2025, 3, 12));
      expect(repository.settings.firstWeekStartDate, DateTime.utc(2025, 3, 10));
      expect(
        repository.settings.hasDismissedFirstWeekSuggestion(
          FirstWeekSuggestion.reminders,
        ),
        isTrue,
      );
      expect(repository.settings.notificationsEnabled, isFalse);
      expect(repository.writes, 2);
      await controller.updateSettings(hasCompletedOnboarding: false);
      await controller.completeOnboarding(now: DateTime(2025, 3, 15));
      expect(repository.settings.firstWeekStartDate, DateTime.utc(2025, 3, 10));
    },
  );

  test(
    'does not enroll already-completed settings or persist a failed completion',
    () async {
      final repository = _MemorySettingsRepository(
        const UserSettings(hasCompletedOnboarding: true),
      );
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await container.read(userSettingsProvider.future);
      final controller = container.read(settingsControllerProvider.notifier);
      await controller.completeOnboarding(now: DateTime(2025, 3, 10));
      expect(repository.settings.firstWeekStartDate, isNull);
      expect(repository.writes, 0);
      await controller.updateSettings(hasCompletedOnboarding: false);
      repository.saveError = const SettingsStorageException('Write failed');
      await expectLater(
        controller.completeOnboarding(),
        throwsA(isA<SettingsStorageException>()),
      );
      expect(repository.settings.hasCompletedOnboarding, isFalse);
      expect(repository.settings.firstWeekStartDate, isNull);
    },
  );

  test('loads settings through the provider', () async {
    final repository = _MemorySettingsRepository(const UserSettings());
    final container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    expect(
      await container.read(userSettingsProvider.future),
      const UserSettings(),
    );
  });

  test('exposes loading while preferences are being loaded', () async {
    final repository = _MemorySettingsRepository(const UserSettings())
      ..loadCompleter = Completer<UserSettings>();
    final container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    final settingsFuture = container.read(userSettingsProvider.future);
    expect(container.read(userSettingsProvider).isLoading, isTrue);

    repository.loadCompleter!.complete(
      const UserSettings(themePreference: ThemePreference.dark),
    );
    expect(
      await settingsFuture,
      const UserSettings(themePreference: ThemePreference.dark),
    );
  });

  test('updates one preference without losing the others', () async {
    final repository = _MemorySettingsRepository(
      const UserSettings(
        themePreference: ThemePreference.system,
        notificationsEnabled: false,
        language: 'es',
      ),
    );
    final container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await container.read(userSettingsProvider.future);

    await container
        .read(settingsControllerProvider.notifier)
        .updateSettings(
          themePreference: ThemePreference.dark,
          accentColor: AccentColorPreference.violet,
        );

    expect(container.read(userSettingsProvider).value, repository.settings);
    expect(repository.settings.themePreference, ThemePreference.dark);
    expect(repository.settings.accentColor, AccentColorPreference.violet);
    expect(repository.settings.notificationsEnabled, isFalse);
    expect(repository.settings.language, 'es');
  });

  test('retains the error state and propagates save failures', () async {
    final repository = _MemorySettingsRepository(const UserSettings())
      ..saveError = const SettingsStorageException('Write failed');
    final container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await container.read(userSettingsProvider.future);

    await expectLater(
      container
          .read(settingsControllerProvider.notifier)
          .saveSettings(
            const UserSettings(themePreference: ThemePreference.dark),
          ),
      throwsA(isA<SettingsStorageException>()),
    );

    expect(container.read(userSettingsProvider).hasError, isTrue);
  });

  test('exposes loading failures through the settings provider', () async {
    final repository = _MemorySettingsRepository(const UserSettings())
      ..loadError = const SettingsStorageException('Read failed');
    final container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(userSettingsProvider.future),
      throwsA(isA<SettingsStorageException>()),
    );
    expect(container.read(userSettingsProvider).hasError, isTrue);
  });

  test(
    'updates onboarding reactively, resets it and skips redundant writes',
    () async {
      final repository = _MemorySettingsRepository(
        const UserSettings(
          language: 'es',
          accentColor: AccentColorPreference.rose,
        ),
      );
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await container.read(userSettingsProvider.future);
      final controller = container.read(settingsControllerProvider.notifier);

      await controller.updateSettings(hasCompletedOnboarding: true);
      expect(
        container
            .read(userSettingsProvider)
            .requireValue
            .hasCompletedOnboarding,
        isTrue,
      );
      expect(repository.settings.language, 'es');
      expect(repository.settings.accentColor, AccentColorPreference.rose);
      await controller.updateSettings(hasCompletedOnboarding: true);
      expect(repository.writes, 1);
      await controller.updateSettings(hasCompletedOnboarding: false);
      expect(
        container
            .read(userSettingsProvider)
            .requireValue
            .hasCompletedOnboarding,
        isFalse,
      );
      expect(repository.settings.hasCompletedOnboarding, isFalse);
    },
  );

  test('serializes overlapping changes without losing preferences', () async {
    final repository = _MemorySettingsRepository(const UserSettings())
      ..saveCompleter = Completer<void>();
    final container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await container.read(userSettingsProvider.future);
    final controller = container.read(settingsControllerProvider.notifier);
    final first = controller.updateSettings(hasCompletedOnboarding: true);
    final second = controller.updateSettings(language: 'es');
    await Future<void>.delayed(Duration.zero);
    expect(repository.writes, 1);
    repository.saveCompleter!.complete();
    await Future.wait([first, second]);
    expect(repository.settings.hasCompletedOnboarding, isTrue);
    expect(repository.settings.language, 'es');
  });

  test(
    'failed onboarding write preserves the previous state and can retry',
    () async {
      final repository = _MemorySettingsRepository(const UserSettings())
        ..saveError = const SettingsStorageException('Write failed');
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await container.read(userSettingsProvider.future);
      final controller = container.read(settingsControllerProvider.notifier);
      await expectLater(
        controller.updateSettings(hasCompletedOnboarding: true),
        throwsA(isA<SettingsStorageException>()),
      );
      expect(container.read(userSettingsProvider).hasError, isTrue);
      expect(
        container
            .read(userSettingsProvider)
            .valueOrNull!
            .hasCompletedOnboarding,
        isFalse,
      );
      expect(repository.settings.hasCompletedOnboarding, isFalse);
      repository.saveError = null;
      await controller.updateSettings(hasCompletedOnboarding: true);
      expect(
        container
            .read(userSettingsProvider)
            .requireValue
            .hasCompletedOnboarding,
        isTrue,
      );
    },
  );

  test('persists, clears and avoids duplicate goal updates', () async {
    final repository = _MemorySettingsRepository(
      const UserSettings(hasCompletedOnboarding: true, language: 'es'),
    );
    final container = ProviderContainer(
      overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await container.read(userSettingsProvider.future);
    final controller = container.read(settingsControllerProvider.notifier);
    final goal = UserGoalSelection(
      goal: UserGoal.other,
      customDescription: '  Plan work  ',
    );
    await controller.updateUserGoal(goal);
    await controller.updateUserGoal(goal);
    expect(repository.writes, 1);
    expect(container.read(userSettingsProvider).requireValue.userGoal, goal);
    await controller.updateSettings(themePreference: ThemePreference.dark);
    expect(repository.settings.userGoal, goal);
    expect(repository.settings.hasCompletedOnboarding, isTrue);
    await controller.updateUserGoal(null);
    expect(repository.settings.userGoal, isNull);
    expect(repository.settings.language, 'es');
  });

  test(
    'propagates goal write errors without replacing the saved goal',
    () async {
      final repository = _MemorySettingsRepository(const UserSettings())
        ..saveError = const SettingsStorageException('Write failed');
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await container.read(userSettingsProvider.future);
      await expectLater(
        container
            .read(settingsControllerProvider.notifier)
            .updateUserGoal(UserGoalSelection(goal: UserGoal.manageReminders)),
        throwsA(isA<SettingsStorageException>()),
      );
      expect(repository.settings.userGoal, isNull);
      expect(container.read(userSettingsProvider).hasError, isTrue);
    },
  );

  test(
    'serializes goal and appearance updates without losing either',
    () async {
      final repository = _MemorySettingsRepository(const UserSettings())
        ..saveCompleter = Completer<void>();
      final container = ProviderContainer(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await container.read(userSettingsProvider.future);
      final controller = container.read(settingsControllerProvider.notifier);
      final goal = controller.updateUserGoal(
        UserGoalSelection(goal: UserGoal.improveProductivity),
      );
      final appearance = controller.updateSettings(
        accentColor: AccentColorPreference.teal,
      );
      await Future<void>.delayed(Duration.zero);
      repository.saveCompleter!.complete();
      await Future.wait([goal, appearance]);
      expect(repository.settings.userGoal?.goal, UserGoal.improveProductivity);
      expect(repository.settings.accentColor, AccentColorPreference.teal);
    },
  );
}
