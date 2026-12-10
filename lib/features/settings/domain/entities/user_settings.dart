class UserSettings {
  const UserSettings({
    this.darkMode = false,
    this.notificationsEnabled = true,
    this.language = 'en',
  });

  final bool darkMode;
  final bool notificationsEnabled;
  final String language;

  UserSettings copyWith({
    bool? darkMode,
    bool? notificationsEnabled,
    String? language,
  }) {
    return UserSettings(
      darkMode: darkMode ?? this.darkMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      language: language ?? this.language,
    );
  }
}
