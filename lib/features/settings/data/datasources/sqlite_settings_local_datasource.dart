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
  int get databaseVersion => 1;

  @override
  String get tableName => 'user_settings';

  @override
  Future<void> onCreateSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableName (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        dark_mode INTEGER NOT NULL DEFAULT 0,
        notifications_enabled INTEGER NOT NULL DEFAULT 1,
        language TEXT NOT NULL DEFAULT 'en'
      )
    ''');
  }

  @override
  Future<void> onUpgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {}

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
      darkMode: (row['dark_mode'] as int? ?? 0) == 1,
      notificationsEnabled: (row['notifications_enabled'] as int? ?? 1) == 1,
      language: row['language'] as String? ?? 'en',
    );
  }

  @override
  Future<void> saveSettings(UserSettings settings) async {
    await (await db).insert(tableName, {
      'id': _settingsId,
      'dark_mode': settings.darkMode ? 1 : 0,
      'notifications_enabled': settings.notificationsEnabled ? 1 : 0,
      'language': settings.language,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
