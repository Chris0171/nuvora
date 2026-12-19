import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

var _databaseSequence = 0;

SQLiteSettingsLocalDataSource _inMemoryDataSource() =>
    SQLiteSettingsLocalDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath:
          'file:settings_test_${_databaseSequence++}?mode=memory&cache=shared',
    );

void main() {
  setUpAll(sqfliteFfiInit);

  test('returns defaults when no settings have been saved', () async {
    final dataSource = _inMemoryDataSource();
    addTearDown(() async => (await dataSource.db).close());

    final settings = await dataSource.getSettings();

    expect(settings.themePreference, ThemePreference.system);
    expect(settings.accentColor, AccentColorPreference.blue);
    expect(settings.notificationsEnabled, isTrue);
    expect(settings.language, 'en');
    expect(settings.hasCompletedOnboarding, isFalse);
    expect(settings.userGoal, isNull);
    expect(settings.firstWeekStartDate, isNull);
    expect(settings.dismissedFirstWeekSuggestions, 0);
    expect(await (await dataSource.db).query('user_settings'), isEmpty);
  });

  test('saves and updates all preference values', () async {
    final dataSource = _inMemoryDataSource();
    addTearDown(() async => (await dataSource.db).close());
    const saved = UserSettings(
      themePreference: ThemePreference.dark,
      accentColor: AccentColorPreference.rose,
      notificationsEnabled: false,
      language: 'es',
      hasCompletedOnboarding: true,
    );

    await dataSource.saveSettings(saved);
    final restored = await dataSource.getSettings();
    expect(restored.themePreference, ThemePreference.dark);
    expect(restored.accentColor, AccentColorPreference.rose);
    expect(restored.notificationsEnabled, isFalse);
    expect(restored.language, 'es');
    expect(restored.hasCompletedOnboarding, isTrue);

    await dataSource.saveSettings(
      restored.copyWith(themePreference: ThemePreference.light, language: 'en'),
    );
    final updated = await dataSource.getSettings();
    expect(updated.themePreference, ThemePreference.light);
    expect(updated.accentColor, AccentColorPreference.rose);
    expect(updated.notificationsEnabled, isFalse);
    expect(updated.language, 'en');
    expect(updated.hasCompletedOnboarding, isTrue);
    await dataSource.saveSettings(
      updated.copyWith(hasCompletedOnboarding: false),
    );
    expect((await dataSource.getSettings()).hasCompletedOnboarding, isFalse);
  });

  test('serializes every theme preference', () async {
    final dataSource = _inMemoryDataSource();
    addTearDown(() async => (await dataSource.db).close());

    for (final preference in ThemePreference.values) {
      await dataSource.saveSettings(UserSettings(themePreference: preference));
      expect((await dataSource.getSettings()).themePreference, preference);
    }
  });

  test('invalid first-week date does not block existing preferences', () async {
    final source = _inMemoryDataSource();
    addTearDown(() async => (await source.db).close());
    await source.saveSettings(
      const UserSettings(hasCompletedOnboarding: true, language: 'es'),
    );
    await (await source.db).update('user_settings', {
      'first_week_start_date': 'invalid-date',
    });
    final restored = await source.getSettings();
    expect(restored.firstWeekStartDate, isNull);
    expect(restored.hasCompletedOnboarding, isTrue);
    expect(restored.language, 'es');
  });

  test('serializes every accent color preference', () async {
    final dataSource = _inMemoryDataSource();
    addTearDown(() async => (await dataSource.db).close());

    for (final preference in AccentColorPreference.values) {
      await dataSource.saveSettings(UserSettings(accentColor: preference));
      expect((await dataSource.getSettings()).accentColor, preference);
    }
  });

  test(
    'round trips each declared goal and rejects invalid stored values',
    () async {
      final source = _inMemoryDataSource();
      addTearDown(() async => (await source.db).close());
      for (final goal in UserGoal.values) {
        await source.saveSettings(
          UserSettings(userGoal: UserGoalSelection(goal: goal)),
        );
        expect((await source.getSettings()).userGoal?.goal, goal);
      }
      await (await source.db).update('user_settings', {
        'primary_goal': 'unknown',
      });
      await expectLater(source.getSettings(), throwsFormatException);
    },
  );

  test(
    'falls back safely when stored enum and boolean values are invalid',
    () async {
      final dataSource = _inMemoryDataSource();
      addTearDown(() async => (await dataSource.db).close());
      await dataSource.saveSettings(const UserSettings());

      final database = await dataSource.db;
      await database.execute('PRAGMA ignore_check_constraints = ON');
      await database.update(
        'user_settings',
        {
          'accent_color': 'ultraviolet',
          'theme_mode': 'automatic',
          'notifications_enabled': 2,
          'has_completed_onboarding': 2,
        },
        where: 'id = ?',
        whereArgs: [1],
      );

      final settings = await dataSource.getSettings();
      expect(settings.accentColor, AccentColorPreference.blue);
      expect(settings.themePreference, ThemePreference.system);
      expect(settings.notificationsEnabled, isFalse);
      expect(settings.hasCompletedOnboarding, isFalse);
    },
  );

  test('preferences survive reopening the local database', () async {
    final directory = await Directory.systemTemp.createTemp(
      'nuvora_settings_test_',
    );
    final databasePath = p.join(directory.path, 'settings.db');
    final first = SQLiteSettingsLocalDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );

    try {
      await first.saveSettings(
        UserSettings(
          themePreference: ThemePreference.dark,
          accentColor: AccentColorPreference.blue,
          notificationsEnabled: false,
          language: 'fr',
          hasCompletedOnboarding: true,
          firstWeekStartDate: DateTime(2025, 6, 6),
          dismissedFirstWeekSuggestions: 5,
          userGoal: UserGoalSelection(
            goal: UserGoal.other,
            customDescription: '  Plan my projects  ',
          ),
        ),
      );
      await (await first.db).close();

      final reopened = SQLiteSettingsLocalDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: databasePath,
      );
      final restored = await reopened.getSettings();
      expect(restored.themePreference, ThemePreference.dark);
      expect(restored.accentColor, AccentColorPreference.blue);
      expect(restored.notificationsEnabled, isFalse);
      expect(restored.language, 'fr');
      expect(restored.hasCompletedOnboarding, isTrue);
      expect(restored.userGoal?.goal, UserGoal.other);
      expect(restored.userGoal?.customDescription, 'Plan my projects');
      expect(restored.firstWeekStartDate, DateTime.utc(2025, 6, 6));
      expect(restored.dismissedFirstWeekSuggestions, 5);
      await (await reopened.db).close();
    } finally {
      await databaseFactoryFfi.deleteDatabase(databasePath);
      await directory.delete(recursive: true);
    }
  });

  test('upgrades existing settings while preserving legacy values', () async {
    final directory = await Directory.systemTemp.createTemp(
      'nuvora_settings_migration_',
    );
    final databasePath = p.join(directory.path, 'settings_v1.db');
    final oldDatabase = await databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE user_settings (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              dark_mode INTEGER NOT NULL DEFAULT 0,
              notifications_enabled INTEGER NOT NULL DEFAULT 1,
              language TEXT NOT NULL DEFAULT 'en'
            )
          ''');
          await db.insert('user_settings', {
            'id': 1,
            'dark_mode': 1,
            'notifications_enabled': 0,
            'language': 'es',
          });
        },
      ),
    );
    await oldDatabase.close();

    final migrated = SQLiteSettingsLocalDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    try {
      final settings = await migrated.getSettings();
      expect(settings.themePreference, ThemePreference.dark);
      expect(settings.accentColor, AccentColorPreference.blue);
      expect(settings.notificationsEnabled, isFalse);
      expect(settings.language, 'es');
      expect(settings.hasCompletedOnboarding, isFalse);
    } finally {
      await (await migrated.db).close();
      await databaseFactoryFfi.deleteDatabase(databasePath);
      await directory.delete(recursive: true);
    }
  });

  test('legacy default dark mode migrates to system preference', () async {
    final directory = await Directory.systemTemp.createTemp(
      'nuvora_settings_migration_',
    );
    final databasePath = p.join(directory.path, 'settings_v1_default.db');
    final oldDatabase = await databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE user_settings (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              dark_mode INTEGER NOT NULL DEFAULT 0,
              notifications_enabled INTEGER NOT NULL DEFAULT 1,
              language TEXT NOT NULL DEFAULT 'en'
            )
          ''');
          await db.insert('user_settings', {'id': 1});
        },
      ),
    );
    await oldDatabase.close();

    final migrated = SQLiteSettingsLocalDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    try {
      expect(
        (await migrated.getSettings()).themePreference,
        ThemePreference.system,
      );
      expect(
        (await migrated.getSettings()).accentColor,
        AccentColorPreference.blue,
      );
    } finally {
      await (await migrated.db).close();
      await databaseFactoryFfi.deleteDatabase(databasePath);
      await directory.delete(recursive: true);
    }
  });

  test('upgrades existing 9B settings with the default accent color', () async {
    final directory = await Directory.systemTemp.createTemp(
      'nuvora_settings_v2_migration_',
    );
    final databasePath = p.join(directory.path, 'settings_v2.db');
    final oldDatabase = await databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE user_settings (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              notifications_enabled INTEGER NOT NULL DEFAULT 1,
              language TEXT NOT NULL DEFAULT 'en',
              theme_mode TEXT NOT NULL DEFAULT 'system'
                CHECK (theme_mode IN ('system', 'light', 'dark'))
            )
          ''');
          await db.insert('user_settings', {
            'id': 1,
            'notifications_enabled': 0,
            'language': 'fr',
            'theme_mode': 'dark',
          });
        },
      ),
    );
    await oldDatabase.close();

    final migrated = SQLiteSettingsLocalDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    try {
      final settings = await migrated.getSettings();
      expect(settings.themePreference, ThemePreference.dark);
      expect(settings.accentColor, AccentColorPreference.blue);
      expect(settings.notificationsEnabled, isFalse);
      expect(settings.language, 'fr');
    } finally {
      await (await migrated.db).close();
      await databaseFactoryFfi.deleteDatabase(databasePath);
      await directory.delete(recursive: true);
    }
  });

  test('migrates version 3 settings without losing preferences', () async {
    final directory = await Directory.systemTemp.createTemp(
      'nuvora_settings_v3_',
    );
    final databasePath = p.join(directory.path, 'settings.db');
    final oldDatabase = await databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE user_settings (
              id INTEGER PRIMARY KEY,
              notifications_enabled INTEGER NOT NULL,
              language TEXT NOT NULL,
              theme_mode TEXT NOT NULL,
              accent_color TEXT NOT NULL
            )
          ''');
          await db.insert('user_settings', {
            'id': 1,
            'notifications_enabled': 0,
            'language': 'es',
            'theme_mode': 'dark',
            'accent_color': 'violet',
          });
        },
      ),
    );
    await oldDatabase.close();

    final migrated = SQLiteSettingsLocalDataSource(
      databaseFactory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    try {
      final settings = await migrated.getSettings();
      expect(settings.hasCompletedOnboarding, isFalse);
      expect(settings.themePreference, ThemePreference.dark);
      expect(settings.accentColor, AccentColorPreference.violet);
      expect(settings.notificationsEnabled, isFalse);
      expect(settings.language, 'es');
      await migrated.saveSettings(
        settings.copyWith(hasCompletedOnboarding: true),
      );
      final restored = await migrated.getSettings();
      expect(restored.hasCompletedOnboarding, isTrue);
      expect(restored.language, 'es');
      expect(restored.accentColor, AccentColorPreference.violet);
    } finally {
      await (await migrated.db).close();
      await databaseFactoryFfi.deleteDatabase(databasePath);
      await directory.delete();
    }
  });

  test(
    'migrates version 5 without enrolling existing users in a first week',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'nuvora_settings_v5_',
      );
      final path = p.join(directory.path, 'settings.db');
      final old = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 5,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE user_settings (
                id INTEGER PRIMARY KEY,
                notifications_enabled INTEGER NOT NULL,
                language TEXT NOT NULL,
                theme_mode TEXT NOT NULL,
                accent_color TEXT NOT NULL,
                has_completed_onboarding INTEGER NOT NULL,
                primary_goal TEXT,
                custom_goal TEXT
              )
            ''');
            await db.insert('user_settings', {
              'id': 1,
              'notifications_enabled': 0,
              'language': 'es',
              'theme_mode': 'dark',
              'accent_color': 'rose',
              'has_completed_onboarding': 1,
              'primary_goal': 'manageReminders',
            });
          },
        ),
      );
      await old.close();
      final source = SQLiteSettingsLocalDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: path,
      );
      try {
        final settings = await source.getSettings();
        expect(settings.hasCompletedOnboarding, isTrue);
        expect(settings.firstWeekStartDate, isNull);
        expect(settings.dismissedFirstWeekSuggestions, 0);
        expect(settings.userGoal?.goal, UserGoal.manageReminders);
        expect(settings.notificationsEnabled, isFalse);
        expect(settings.language, 'es');
      } finally {
        await (await source.db).close();
        await databaseFactoryFfi.deleteDatabase(path);
        await directory.delete();
      }
    },
  );

  test(
    'migrates version 4 without changing onboarding or preferences',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'nuvora_settings_v4_',
      );
      final path = p.join(directory.path, 'settings.db');
      final old = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: (db, version) async {
            await db.execute('''
            CREATE TABLE user_settings (
              id INTEGER PRIMARY KEY,
              notifications_enabled INTEGER NOT NULL,
              language TEXT NOT NULL,
              theme_mode TEXT NOT NULL,
              accent_color TEXT NOT NULL,
              has_completed_onboarding INTEGER NOT NULL
            )
          ''');
            await db.insert('user_settings', {
              'id': 1,
              'notifications_enabled': 0,
              'language': 'es',
              'theme_mode': 'dark',
              'accent_color': 'rose',
              'has_completed_onboarding': 1,
            });
          },
        ),
      );
      await old.close();
      final source = SQLiteSettingsLocalDataSource(
        databaseFactory: databaseFactoryFfi,
        databasePath: path,
      );
      try {
        final settings = await source.getSettings();
        expect(settings.userGoal, isNull);
        expect(settings.hasCompletedOnboarding, isTrue);
        expect(settings.language, 'es');
        expect(settings.accentColor, AccentColorPreference.rose);
        await source.saveSettings(
          settings.copyWith(
            userGoal: UserGoalSelection(goal: UserGoal.organizeTasks),
          ),
        );
        final saved = await source.getSettings();
        expect(saved.userGoal?.goal, UserGoal.organizeTasks);
        expect(saved.hasCompletedOnboarding, isTrue);
        expect(saved.notificationsEnabled, isFalse);
        await source.saveSettings(saved.copyWith(clearUserGoal: true));
        expect((await source.getSettings()).userGoal, isNull);
      } finally {
        await (await source.db).close();
        await databaseFactoryFfi.deleteDatabase(path);
        await directory.delete();
      }
    },
  );
}
