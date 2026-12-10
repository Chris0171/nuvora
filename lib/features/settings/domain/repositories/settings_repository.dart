import 'package:nuvora/features/settings/domain/entities/user_settings.dart';

abstract class SettingsRepository {
  Future<UserSettings> getSettings();
  Future<void> saveSettings(UserSettings settings);
}

class SettingsException implements Exception {
  const SettingsException(this.message);

  final String message;

  @override
  String toString() => 'SettingsException: $message';
}

class SettingsStorageException extends SettingsException {
  const SettingsStorageException(super.message);
}
