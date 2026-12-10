import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/settings/application/controllers/settings_controller.dart';
import 'package:nuvora/features/settings/application/controllers/settings_provider.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';

class _MemorySettingsRepository implements SettingsRepository {
  _MemorySettingsRepository(this.settings);

  UserSettings settings;
  Object? loadError;
  Object? saveError;
  Completer<UserSettings>? loadCompleter;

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
    if (saveError != null) throw saveError!;
    settings = value;
  }
}

void main() {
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
}
