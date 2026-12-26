import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl({required this.dataSource});

  final SettingsLocalDataSource dataSource;
  static final AppLogger _log = AppLogger('SettingsRepository');

  @override
  Future<UserSettings> getSettings() async {
    try {
      return await dataSource.getSettings();
    } on SettingsException {
      rethrow;
    } catch (error, stackTrace) {
      _log.error('Failed to load settings', error, stackTrace);
      throw const SettingsStorageException('Failed to load settings');
    }
  }

  @override
  Future<void> saveSettings(UserSettings settings) async {
    try {
      await dataSource.saveSettings(settings);
    } on StaleDataException {
      rethrow;
    } on SettingsException {
      rethrow;
    } catch (error, stackTrace) {
      _log.error('Failed to save settings', error, stackTrace);
      throw const SettingsStorageException('Failed to save settings');
    }
  }
}
