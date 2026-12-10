enum ThemePreference { system, light, dark }

enum AccentColorPreference {
  blue(0xFF3B82F6),
  indigo(0xFF6366F1),
  teal(0xFF0F766E),
  violet(0xFF8B5CF6),
  rose(0xFFE11D48);

  const AccentColorPreference(this.seedColorValue);

  final int seedColorValue;
}

class UserSettings {
  const UserSettings({
    this.themePreference = ThemePreference.system,
    this.accentColor = AccentColorPreference.blue,
    this.notificationsEnabled = true,
    this.language = 'en',
  });

  final ThemePreference themePreference;
  final AccentColorPreference accentColor;
  final bool notificationsEnabled;
  final String language;

  UserSettings copyWith({
    ThemePreference? themePreference,
    AccentColorPreference? accentColor,
    bool? notificationsEnabled,
    String? language,
  }) {
    return UserSettings(
      themePreference: themePreference ?? this.themePreference,
      accentColor: accentColor ?? this.accentColor,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      language: language ?? this.language,
    );
  }
}
