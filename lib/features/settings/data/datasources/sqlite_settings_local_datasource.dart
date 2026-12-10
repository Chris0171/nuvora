import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class SQLiteSettingsLocalDataSource extends SqliteDatasourceBase
    implements SettingsLocalDataSource {
  SQLiteSettingsLocalDataSource({super.databaseFactory, super.databasePath});

  static const _settingsId = 1;

  @override
  String get databaseName => 'nuvora_settings.db';

  @override
  int get databaseVersion => 3;

  @override
  String get tableName => 'user_settings';

  @override
  Future<void> onCreateSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableName (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        notifications_enabled INTEGER NOT NULL DEFAULT 1,
        language TEXT NOT NULL DEFAULT 'en',
        theme_mode TEXT NOT NULL DEFAULT 'system'
          CHECK (theme_mode IN ('system', 'light', 'dark')),
        accent_color TEXT NOT NULL DEFAULT 'blue'
          CHECK (accent_color IN ('indigo', 'blue', 'teal', 'violet', 'rose'))
      )
    ''');
  }

  @override
  Future<void> onUpgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('''
        ALTER TABLE $tableName
        ADD COLUMN theme_mode TEXT NOT NULL DEFAULT 'system'
          CHECK (theme_mode IN ('system', 'light', 'dark'))
      ''');
      await db.execute('''
        UPDATE $tableName
        SET theme_mode = CASE WHEN dark_mode = 1 THEN 'dark' ELSE 'system' END
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('''
        ALTER TABLE $tableName
        ADD COLUMN accent_color TEXT NOT NULL DEFAULT 'blue'
          CHECK (accent_color IN ('indigo', 'blue', 'teal', 'violet', 'rose'))
      ''');
    }
  }

  @override
  Future<UserSettings> getSettings() async {
    final rows = await (await db).query(
      tableName,
      where: 'id = ?',
      whereArgs: [_settingsId],
      limit: 1,
    );
    if (rows.isEmpty) return const UserSettings();

    final row = rows.single;
    return UserSettings(
      themePreference: _themePreferenceFromValue(row['theme_mode'] as String?),
      accentColor: _accentColorFromValue(row['accent_color'] as String?),
      notificationsEnabled: (row['notifications_enabled'] as int? ?? 1) == 1,
      language: row['language'] as String? ?? 'en',
    );
  }

  AccentColorPreference _accentColorFromValue(String? value) {
    if (value == null) return AccentColorPreference.blue;
    for (final preference in AccentColorPreference.values) {
      if (preference.name == value) return preference;
    }
    logger.warning('Invalid stored accent color; using blue', value);
    return AccentColorPreference.blue;
  }

  ThemePreference _themePreferenceFromValue(String? value) {
    if (value == null) return ThemePreference.system;
    for (final preference in ThemePreference.values) {
      if (preference.name == value) return preference;
    }
    logger.warning('Invalid stored theme preference; using system', value);
    return ThemePreference.system;
  }

  @override
  Future<void> saveSettings(UserSettings settings) async {
    await (await db).insert(tableName, {
      'id': _settingsId,
      'notifications_enabled': settings.notificationsEnabled ? 1 : 0,
      'language': settings.language,
      'theme_mode': settings.themePreference.name,
      'accent_color': settings.accentColor.name,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
