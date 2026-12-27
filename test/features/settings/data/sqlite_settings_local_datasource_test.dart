import 'dart:io';

import '../../../support/sqlite_test_access.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
import 'package:nuvora/features/settings/domain/entities/user_goal.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

var _databaseSequence = 0;

SQLiteSettingsLocalDataSource _inMemoryDataSource() =>
    SQLiteSettingsLocalDataSource(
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
    expect(settings.language, 'es');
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

  test('falls back for invalid appearance and notification values', () async {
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
      },
      where: 'id = ?',
      whereArgs: [1],
    );

    final settings = await dataSource.getSettings();
    expect(settings.accentColor, AccentColorPreference.blue);
    expect(settings.themePreference, ThemePreference.system);
    expect(settings.notificationsEnabled, isFalse);
    expect(settings.hasCompletedOnboarding, isFalse);
    await database.update('user_settings', {'has_completed_onboarding': 2});
    final original = await database.query('user_settings');
    await expectLater(dataSource.getSettings(), throwsFormatException);
    expect(await database.query('user_settings'), original);
  });

  test('preferences survive reopening the local database', () async {
    final directory = await Directory.systemTemp.createTemp(
      'nuvora_settings_test_',
    );
    final databasePath = p.join(directory.path, 'settings.db');
    final first = SQLiteSettingsLocalDataSource(databasePath: databasePath);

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

  test(
    'new settings default to Spanish and an English choice survives reopening',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'nuvora_language_',
      );
      final path = p.join(directory.path, 'settings.db');
      final first = SQLiteSettingsLocalDataSource(databasePath: path);
      final defaults = await first.getSettings();
      expect(defaults.language, 'es');
      await first.saveSettings(
        defaults.copyWith(
          language: 'en',
          themePreference: ThemePreference.dark,
          accentColor: AccentColorPreference.violet,
        ),
      );
      await (await first.db).close();
      final reopened = SQLiteSettingsLocalDataSource(databasePath: path);
      try {
        final settings = await reopened.getSettings();
        expect(settings.language, 'en');
        expect(settings.themePreference, ThemePreference.dark);
        expect(settings.accentColor, AccentColorPreference.violet);
      } finally {
        await (await reopened.db).close();
        await databaseFactoryFfi.deleteDatabase(path);
        await directory.delete();
      }
    },
  );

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

    final migrated = SQLiteSettingsLocalDataSource(databasePath: databasePath);
    try {
      final settings = await migrated.getSettings();
      expect(settings.themePreference, ThemePreference.dark);
      expect(settings.accentColor, AccentColorPreference.blue);
      expect(settings.notificationsEnabled, isFalse);
      expect(settings.language, 'es');
      expect(settings.hasCompletedOnboarding, isTrue);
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

    final migrated = SQLiteSettingsLocalDataSource(databasePath: databasePath);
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

    final migrated = SQLiteSettingsLocalDataSource(databasePath: databasePath);
    try {
      final settings = await migrated.getSettings();
      expect(settings.themePreference, ThemePreference.dark);
      expect(settings.accentColor, AccentColorPreference.blue);
      expect(settings.notificationsEnabled, isFalse);
      expect(settings.language, 'fr');
      expect(settings.hasCompletedOnboarding, isTrue);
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

    final migrated = SQLiteSettingsLocalDataSource(databasePath: databasePath);
    try {
      final settings = await migrated.getSettings();
      expect(settings.hasCompletedOnboarding, isTrue);
      expect(settings.themePreference, ThemePreference.dark);
      expect(settings.accentColor, AccentColorPreference.violet);
      expect(settings.notificationsEnabled, isFalse);
      expect(settings.language, 'es');
      expect(settings.userGoal, isNull);
      expect(settings.firstWeekStartDate, isNull);
      await migrated.saveSettings(
        settings.copyWith(hasCompletedOnboarding: false),
      );
      expect((await migrated.getSettings()).hasCompletedOnboarding, isFalse);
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
      final source = SQLiteSettingsLocalDataSource(databasePath: path);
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
      final source = SQLiteSettingsLocalDataSource(databasePath: path);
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

  test(
    'migrates an empty v3 database and retains completion on reopen',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'settings_v3_empty_',
      );
      final path = p.join(directory.path, 'settings.db');
      final old = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, version) => db.execute('''
          CREATE TABLE user_settings (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            notifications_enabled INTEGER NOT NULL DEFAULT 1,
            language TEXT NOT NULL DEFAULT 'en',
            theme_mode TEXT NOT NULL DEFAULT 'system',
            accent_color TEXT NOT NULL DEFAULT 'blue'
          )
        '''),
        ),
      );
      await old.close();

      final first = SQLiteSettingsLocalDataSource(databasePath: path);
      final settings = await first.getSettings();
      expect(settings.hasCompletedOnboarding, isTrue);
      expect(settings.language, 'en');
      expect(settings.firstWeekStartDate, isNull);
      expect(await (await first.db).query('user_settings'), hasLength(1));
      await (await first.db).close();

      final reopened = SQLiteSettingsLocalDataSource(databasePath: path);
      try {
        expect((await reopened.getSettings()).hasCompletedOnboarding, isTrue);
        expect(await (await reopened.db).query('user_settings'), hasLength(1));
        expect(await (await reopened.db).getVersion(), 8);
      } finally {
        await (await reopened.db).close();
        await databaseFactoryFfi.deleteDatabase(path);
        await directory.delete();
      }
    },
  );

  for (final version in [1, 2, 4, 5, 6]) {
    test(
      'preserves expected onboarding for empty v$version settings',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'settings_empty_v${version}_',
        );
        final path = p.join(directory.path, 'settings.db');
        final old = await databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(
            version: version,
            onCreate: (db, version) => db.execute('''
            CREATE TABLE user_settings (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              ${version == 1 ? 'dark_mode INTEGER NOT NULL DEFAULT 0,' : ''}
              notifications_enabled INTEGER NOT NULL DEFAULT 1,
              language TEXT NOT NULL DEFAULT 'en'
              ${version >= 2 ? ", theme_mode TEXT NOT NULL DEFAULT 'system'" : ''}
              ${version >= 3 ? ", accent_color TEXT NOT NULL DEFAULT 'blue'" : ''}
              ${version >= 4 ? ', has_completed_onboarding INTEGER NOT NULL DEFAULT 0' : ''}
              ${version >= 5 ? ', primary_goal TEXT, custom_goal TEXT' : ''}
              ${version >= 6 ? ', first_week_start_date TEXT, dismissed_first_week_suggestions INTEGER NOT NULL DEFAULT 0' : ''}
            )
          '''),
          ),
        );
        await old.close();

        final source = SQLiteSettingsLocalDataSource(databasePath: path);
        try {
          expect(
            (await source.getSettings()).hasCompletedOnboarding,
            version < 4,
          );
          final rows = await (await source.db).query('user_settings');
          expect(rows, hasLength(version < 4 ? 1 : 0));
        } finally {
          await (await source.db).close();
          await databaseFactoryFfi.deleteDatabase(path);
          await directory.delete();
        }
      },
    );
  }

  for (final completed in [false, true]) {
    test(
      'preserves v6 onboarding=$completed and nullable preferences',
      () async {
        final directory = await Directory.systemTemp.createTemp('settings_v6_');
        final path = p.join(directory.path, 'settings.db');
        final oldDb = await databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(
            version: 6,
            onCreate: (db, version) async {
              await db.execute('''
                CREATE TABLE user_settings (
                  id INTEGER PRIMARY KEY,
                  notifications_enabled INTEGER NOT NULL,
                  language TEXT NOT NULL,
                  theme_mode TEXT NOT NULL,
                  accent_color TEXT NOT NULL,
                  has_completed_onboarding INTEGER NOT NULL,
                  primary_goal TEXT, custom_goal TEXT,
                  first_week_start_date TEXT,
                  dismissed_first_week_suggestions INTEGER NOT NULL DEFAULT 0
                )
              ''');
              await db.insert('user_settings', {
                'id': 1,
                'notifications_enabled': 0,
                'language': 'es',
                'theme_mode': 'dark',
                'accent_color': 'rose',
                'has_completed_onboarding': completed ? 1 : 0,
              });
            },
          ),
        );
        final original = (await oldDb.query('user_settings')).single;
        await oldDb.close();

        final migrated = SQLiteSettingsLocalDataSource(databasePath: path);
        try {
          final settings = await migrated.getSettings();
          expect(settings.hasCompletedOnboarding, completed);
          expect(settings.userGoal, isNull);
          expect(settings.firstWeekStartDate, isNull);
          final row = (await (await migrated.db).query('user_settings')).single;
          for (final entry in original.entries) {
            expect(row[entry.key], entry.value);
          }
        } finally {
          await (await migrated.db).close();
          await databaseFactoryFfi.deleteDatabase(path);
          await directory.delete();
        }
      },
    );
  }

  for (final version in [4, 5, 6]) {
    for (final completed in [false, true]) {
      for (final legacyColumn in [false, true]) {
        test(
          'preserves v$version onboarding=$completed with legacy column=$legacyColumn',
          () async {
            final directory = await Directory.systemTemp.createTemp(
              'settings_v${version}_',
            );
            final path = p.join(directory.path, 'settings.db');
            final old = await databaseFactoryFfi.openDatabase(
              path,
              options: OpenDatabaseOptions(
                version: version,
                onCreate: (db, version) async {
                  await db.execute('''
                    CREATE TABLE user_settings (
                      id INTEGER PRIMARY KEY CHECK (id = 1),
                      ${legacyColumn ? 'dark_mode INTEGER NOT NULL DEFAULT 0,' : ''}
                      notifications_enabled INTEGER NOT NULL DEFAULT 1,
                      language TEXT NOT NULL DEFAULT 'en',
                      theme_mode TEXT NOT NULL DEFAULT 'system',
                      accent_color TEXT NOT NULL DEFAULT 'blue',
                      has_completed_onboarding INTEGER NOT NULL DEFAULT 0
                      ${version >= 5 ? ', primary_goal TEXT, custom_goal TEXT' : ''}
                      ${version >= 6 ? ', first_week_start_date TEXT, dismissed_first_week_suggestions INTEGER NOT NULL DEFAULT 0' : ''}
                    )
                  ''');
                  await db.insert('user_settings', {
                    'id': 1,
                    if (legacyColumn) 'dark_mode': 1,
                    'notifications_enabled': 0,
                    'language': 'es',
                    'theme_mode': 'dark',
                    'accent_color': 'violet',
                    'has_completed_onboarding': completed ? 1 : 0,
                    if (version >= 5) ...{
                      'primary_goal': 'other',
                      'custom_goal': 'Plan projects',
                    },
                    if (version >= 6) ...{
                      'first_week_start_date': '2025-02-01',
                      'dismissed_first_week_suggestions': 3,
                    },
                  });
                },
              ),
            );
            final original = (await old.query('user_settings')).single;
            await old.close();

            final source = SQLiteSettingsLocalDataSource(databasePath: path);
            try {
              final settings = await source.getSettings();
              expect(settings.hasCompletedOnboarding, completed);
              expect(settings.language, 'es');
              expect(settings.themePreference, ThemePreference.dark);
              expect(settings.accentColor, AccentColorPreference.violet);
              expect(settings.notificationsEnabled, isFalse);
              final database = await source.db;
              final rows = await database.query('user_settings');
              expect(rows, hasLength(1));
              for (final entry in original.entries) {
                expect(rows.single[entry.key], entry.value);
              }
              expect(await database.getVersion(), 8);
            } finally {
              await (await source.db).close();
              await databaseFactoryFfi.deleteDatabase(path);
              await directory.delete();
            }
          },
        );
      }
    }
  }

  for (final completed in [false, true]) {
    test(
      'migrates v7 onboarding=$completed without changing settings',
      () async {
        final directory = await Directory.systemTemp.createTemp('settings_v7_');
        final path = p.join(directory.path, 'settings.db');
        final old = await databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(
            version: 7,
            onCreate: (db, version) async {
              await db.execute('''
              CREATE TABLE user_settings (
                id INTEGER PRIMARY KEY,
                notifications_enabled INTEGER NOT NULL,
                language TEXT NOT NULL,
                theme_mode TEXT NOT NULL,
                accent_color TEXT NOT NULL,
                has_completed_onboarding INTEGER NOT NULL,
                primary_goal TEXT, custom_goal TEXT,
                first_week_start_date TEXT,
                dismissed_first_week_suggestions INTEGER NOT NULL
              )
            ''');
              await db.insert('user_settings', {
                'id': 1,
                'notifications_enabled': 0,
                'language': 'es',
                'theme_mode': 'dark',
                'accent_color': 'violet',
                'has_completed_onboarding': completed ? 1 : 0,
                'primary_goal': 'other',
                'custom_goal': 'Plan projects',
                'first_week_start_date': '2025-02-01',
                'dismissed_first_week_suggestions': 3,
              });
            },
          ),
        );
        final original = (await old.query('user_settings')).single;
        await old.close();
        final source = SQLiteSettingsLocalDataSource(databasePath: path);
        try {
          final settings = await source.getSettings();
          expect(settings.hasCompletedOnboarding, completed);
          expect(settings.onboardingStage, OnboardingStage.notStarted);
          expect(settings.onboardingTaskId, isNull);
          expect(settings.onboardingReminderId, isNull);
          final database = await source.db;
          final row = (await database.query('user_settings')).single;
          for (final entry in original.entries) {
            expect(row[entry.key], entry.value);
          }
          expect(await database.getVersion(), 8);
        } finally {
          await (await source.db).close();
          await databaseFactoryFfi.deleteDatabase(path);
          await directory.delete();
        }
      },
    );
  }

  test(
    'a null onboarding state is rejected without changing the row',
    () async {
      final directory = await Directory.systemTemp.createTemp('settings_null_');
      final path = p.join(directory.path, 'settings.db');
      final old = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 8,
          onCreate: (db, version) async {
            await db.execute('''
            CREATE TABLE user_settings (
              id INTEGER PRIMARY KEY,
              has_completed_onboarding INTEGER
            )
          ''');
            await db.insert('user_settings', {
              'id': 1,
              'has_completed_onboarding': null,
            });
          },
        ),
      );
      final original = await old.query('user_settings');
      await old.close();
      final source = SQLiteSettingsLocalDataSource(databasePath: path);
      try {
        await expectLater(source.getSettings(), throwsFormatException);
        expect(await (await source.db).query('user_settings'), original);
      } finally {
        await (await source.db).close();
        await databaseFactoryFfi.deleteDatabase(path);
        await directory.delete();
      }
    },
  );

  test('rolls back a failed legacy migration without losing data', () async {
    final directory = await Directory.systemTemp.createTemp('settings_error_');
    final path = p.join(directory.path, 'settings.db');
    final old = await databaseFactoryFfi.openDatabase(
      path,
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
          await db.execute('''
            CREATE TRIGGER reject_update BEFORE UPDATE ON user_settings
            BEGIN SELECT RAISE(ABORT, 'migration failed'); END
          ''');
        },
      ),
    );
    final original = await old.query('user_settings');
    await old.close();

    final migrated = SQLiteSettingsLocalDataSource(databasePath: path);
    await expectLater(
      migrated.getSettings(),
      throwsA(isA<DatabaseException>()),
    );
    final reopened = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(version: 3),
    );
    try {
      expect(await reopened.getVersion(), 3);
      expect(await reopened.query('user_settings'), original);
      final columns = await reopened.rawQuery(
        'PRAGMA table_info(user_settings)',
      );
      expect(
        columns.map((column) => column['name']),
        isNot(contains('has_completed_onboarding')),
      );
    } finally {
      await reopened.close();
      await databaseFactoryFfi.deleteDatabase(path);
      await directory.delete();
    }
  });
}
