import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class SQLiteSettingsLocalDataSource extends SqliteDatasourceBase
    implements SettingsLocalDataSource {
  SQLiteSettingsLocalDataSource({super.databaseFactory, super.databasePath});

  static const _settingsId = 1;

  @override
  String get databaseName => 'nuvora_settings.db';

  @override
  int get databaseVersion => 6;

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
          CHECK (accent_color IN ('indigo', 'blue', 'teal', 'violet', 'rose')),
        has_completed_onboarding INTEGER NOT NULL DEFAULT 0
          CHECK (has_completed_onboarding IN (0, 1)),
        primary_goal TEXT,
        custom_goal TEXT,
        first_week_start_date TEXT,
        dismissed_first_week_suggestions INTEGER NOT NULL DEFAULT 0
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
    if (oldVersion < 4) {
      await db.execute('''
        ALTER TABLE $tableName
        ADD COLUMN has_completed_onboarding INTEGER NOT NULL DEFAULT 0
          CHECK (has_completed_onboarding IN (0, 1))
      ''');
    }
    if (oldVersion < 5) {
      await db.execute('ALTER TABLE $tableName ADD COLUMN primary_goal TEXT');
      await db.execute('ALTER TABLE $tableName ADD COLUMN custom_goal TEXT');
    }
    if (oldVersion < 6) {
      await db.execute(
        'ALTER TABLE $tableName ADD COLUMN first_week_start_date TEXT',
      );
      await db.execute(
        'ALTER TABLE $tableName ADD COLUMN dismissed_first_week_suggestions INTEGER NOT NULL DEFAULT 0',
      );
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
      hasCompletedOnboarding:
          (row['has_completed_onboarding'] as int? ?? 0) == 1,
      userGoal: _goalFromRow(row),
      firstWeekStartDate: _firstWeekDateFromValue(
        row['first_week_start_date'] as String?,
      ),
      dismissedFirstWeekSuggestions:
          row['dismissed_first_week_suggestions'] as int? ?? 0,
    );
  }

  DateTime? _firstWeekDateFromValue(String? value) {
    if (value == null) return null;
    final date = DateTime.tryParse(value);
    if (date == null || firstWeekDateKey(date) != value) {
      logger.warning(
        'Invalid first-week start date; experience unavailable',
        value,
      );
      return null;
    }
    return DateTime.utc(date.year, date.month, date.day);
  }

  UserGoalSelection? _goalFromRow(Map<String, Object?> row) {
    final goalName = row['primary_goal'] as String?;
    final description = row['custom_goal'] as String?;
    if (goalName == null && description == null) return null;
    final goals = UserGoal.values.where((goal) => goal.name == goalName);
    if (goals.isEmpty) {
      throw FormatException('Stored user goal is invalid');
    }
    try {
      return UserGoalSelection(
        goal: goals.single,
        customDescription: description,
      );
    } on ArgumentError catch (error) {
      throw FormatException('Stored user goal is invalid', error);
    }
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
      'has_completed_onboarding': settings.hasCompletedOnboarding ? 1 : 0,
      'primary_goal': settings.userGoal?.goal.name,
      'custom_goal': settings.userGoal?.customDescription,
      'first_week_start_date': settings.firstWeekStartDate == null
          ? null
          : firstWeekDateKey(settings.firstWeekStartDate!),
      'dismissed_first_week_suggestions':
          settings.dismissedFirstWeekSuggestions,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
