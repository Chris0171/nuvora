import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final class SQLiteSettingsLocalDataSource extends SqliteDatasourceBase
    implements SettingsLocalDataSource {
  SQLiteSettingsLocalDataSource({
    super.databaseFactory,
    super.databasePath,
    super.sharedDatabase,
  });

  static const _settingsId = 1;

  @override
  String get databaseName => NuvoraDatabase.filename;

  @override
  int get databaseVersion => 8;

  @override
  String get tableName => 'user_settings';

  @override
  Future<void> onCreateSchema(SqliteSchemaExecutor db, int version) async {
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
        dismissed_first_week_suggestions INTEGER NOT NULL DEFAULT 0,
        onboarding_stage TEXT NOT NULL DEFAULT 'notStarted',
        onboarding_welcome_page INTEGER NOT NULL DEFAULT 0,
        onboarding_task_id TEXT,
        onboarding_reminder_id TEXT
      )
    ''');
  }

  @override
  Future<void> onUpgradeSchema(
    SqliteSchemaExecutor db,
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
    if (oldVersion < 4 && newVersion >= 7) {
      final updated = await db.update(
        tableName,
        {'has_completed_onboarding': 1},
        where: 'id = ?',
        whereArgs: [_settingsId],
      );
      if (updated == 0) {
        await db.insert(tableName, {
          'id': _settingsId,
          'notifications_enabled': 1,
          'language': 'en',
          'theme_mode': 'system',
          'accent_color': 'blue',
          'has_completed_onboarding': 1,
        });
      }
    }
    if (oldVersion < 8) {
      await db.execute(
        "ALTER TABLE $tableName ADD COLUMN onboarding_stage TEXT NOT NULL DEFAULT 'notStarted'",
      );
      await db.execute(
        'ALTER TABLE $tableName ADD COLUMN onboarding_welcome_page INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE $tableName ADD COLUMN onboarding_task_id TEXT',
      );
      await db.execute(
        'ALTER TABLE $tableName ADD COLUMN onboarding_reminder_id TEXT',
      );
    }
  }

  @override
  Future<UserSettings> getSettings() => withGenerationRead((
    database,
    generation,
  ) async {
    final rows = await database.query(
      tableName,
      where: 'id = ?',
      whereArgs: [_settingsId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return UserSettings(language: 'es', dataGeneration: generation);
    }

    final row = rows.single;
    final onboarding = row['has_completed_onboarding'];
    if (onboarding is! int || (onboarding != 0 && onboarding != 1)) {
      throw const FormatException('Stored onboarding state is invalid');
    }
    final stageName = row['onboarding_stage'];
    final stages = OnboardingStage.values.where(
      (stage) => stage.name == stageName,
    );
    final page = row['onboarding_welcome_page'];
    final taskId = row['onboarding_task_id'];
    final reminderId = row['onboarding_reminder_id'];
    if (stages.isEmpty ||
        page is! int ||
        page < 0 ||
        page > 2 ||
        (taskId != null && (taskId is! String || taskId.isEmpty)) ||
        (reminderId != null && (reminderId is! String || reminderId.isEmpty))) {
      throw const FormatException('Stored onboarding progress is invalid');
    }
    return UserSettings(
      dataGeneration: generation,
      themePreference: _themePreferenceFromValue(row['theme_mode'] as String?),
      accentColor: _accentColorFromValue(row['accent_color'] as String?),
      notificationsEnabled: (row['notifications_enabled'] as int? ?? 1) == 1,
      language: row['language'] as String? ?? 'en',
      hasCompletedOnboarding: onboarding == 1,
      userGoal: _goalFromRow(row),
      firstWeekStartDate: _firstWeekDateFromValue(
        row['first_week_start_date'] as String?,
      ),
      dismissedFirstWeekSuggestions:
          row['dismissed_first_week_suggestions'] as int? ?? 0,
      onboardingStage: stages.single,
      onboardingWelcomePage: page,
      onboardingTaskId: taskId as String?,
      onboardingReminderId: reminderId as String?,
    );
  });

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
  Future<void> saveSettings(UserSettings settings) =>
      withGenerationWrite(settings.dataGeneration, (database) async {
        await database.insert(tableName, {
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
          'onboarding_stage': settings.onboardingStage.name,
          'onboarding_welcome_page': settings.onboardingWelcomePage,
          'onboarding_task_id': settings.onboardingTaskId,
          'onboarding_reminder_id': settings.onboardingReminderId,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      });
}
