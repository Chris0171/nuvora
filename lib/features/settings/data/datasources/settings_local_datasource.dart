import 'package:nuvora/features/settings/domain/entities/user_settings.dart';

abstract class SettingsLocalDataSource {
  Future<UserSettings> getSettings();
  Future<void> saveSettings(UserSettings settings);
}
