import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:nuvora/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';

class _FakeSettingsDataSource implements SettingsLocalDataSource {
  UserSettings settings = const UserSettings();
  Object? readError;
  Object? writeError;

  @override
  Future<UserSettings> getSettings() async {
    if (readError != null) throw readError!;
    return settings;
  }

  @override
  Future<void> saveSettings(UserSettings value) async {
    if (writeError != null) throw writeError!;
    settings = value;
  }
}

void main() {
  test('delegates reads and writes to the local datasource', () async {
    final dataSource = _FakeSettingsDataSource();
    final repository = SettingsRepositoryImpl(dataSource: dataSource);
    const settings = UserSettings(
      themePreference: ThemePreference.dark,
      notificationsEnabled: false,
      language: 'de',
    );

    expect(await repository.getSettings(), const UserSettings());
    await repository.saveSettings(settings);
    expect(await repository.getSettings(), settings);
  });

  test('translates datasource read failures to a settings storage error', () {
    final dataSource = _FakeSettingsDataSource()
      ..readError = StateError('database unavailable');
    final repository = SettingsRepositoryImpl(dataSource: dataSource);

    expect(repository.getSettings(), throwsA(isA<SettingsStorageException>()));
  });

  test('translates datasource write failures to a settings storage error', () {
    final dataSource = _FakeSettingsDataSource()
      ..writeError = StateError('database unavailable');
    final repository = SettingsRepositoryImpl(dataSource: dataSource);

    expect(
      repository.saveSettings(const UserSettings()),
      throwsA(isA<SettingsStorageException>()),
    );
  });

  test('preserves stale-data errors', () async {
    final dataSource = _FakeSettingsDataSource()
      ..writeError = const StaleDataException(0, 1);
    final repository = SettingsRepositoryImpl(dataSource: dataSource);
    await expectLater(
      repository.saveSettings(const UserSettings()),
      throwsA(isA<StaleDataException>()),
    );
  });
}
