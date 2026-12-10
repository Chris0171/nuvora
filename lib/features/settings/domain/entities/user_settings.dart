enum ThemePreference { system, light, dark }

class UserSettings {
  const UserSettings({
    this.themePreference = ThemePreference.system,
    this.notificationsEnabled = true,
    this.language = 'en',
  });

  final ThemePreference themePreference;
  final bool notificationsEnabled;
  final String language;

  UserSettings copyWith({
    ThemePreference? themePreference,
    bool? notificationsEnabled,
    String? language,
  }) {
    return UserSettings(
      themePreference: themePreference ?? this.themePreference,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      language: language ?? this.language,
    );
  }
}
