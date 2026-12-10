import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';

final settingsLocalDataSourceProvider = Provider<SettingsLocalDataSource>(
  (ref) => SQLiteSettingsLocalDataSource(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepositoryImpl(
    dataSource: ref.watch(settingsLocalDataSourceProvider),
  ),
);

class SettingsController extends AsyncNotifier<UserSettings> {
  @override
  Future<UserSettings> build() =>
      ref.watch(settingsRepositoryProvider).getSettings();

  Future<void> saveSettings(UserSettings settings) async {
    final previous = state;
    state = const AsyncLoading<UserSettings>().copyWithPrevious(previous);
    try {
      await ref.read(settingsRepositoryProvider).saveSettings(settings);
      state = AsyncData(settings);
    } catch (error, stackTrace) {
      state = AsyncError<UserSettings>(
        error,
        stackTrace,
      ).copyWithPrevious(previous);
      rethrow;
    }
  }

  Future<void> updateSettings({
    ThemePreference? themePreference,
    AccentColorPreference? accentColor,
    bool? notificationsEnabled,
    String? language,
  }) async {
    final repository = ref.read(settingsRepositoryProvider);
    final current = state.valueOrNull ?? await repository.getSettings();
    await saveSettings(
      current.copyWith(
        themePreference: themePreference,
        accentColor: accentColor,
        notificationsEnabled: notificationsEnabled,
        language: language,
      ),
    );
  }
}
