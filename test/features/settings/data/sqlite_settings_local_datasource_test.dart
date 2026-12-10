import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/settings/domain/entities/user_settings.dart';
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
    );

    await dataSource.saveSettings(saved);
    final restored = await dataSource.getSettings();
    expect(restored.themePreference, ThemePreference.dark);
    expect(restored.accentColor, AccentColorPreference.rose);
    expect(restored.notificationsEnabled, isFalse);
    expect(restored.language, 'es');

    await dataSource.saveSettings(
      restored.copyWith(themePreference: ThemePreference.light, language: 'en'),
    );
    final updated = await dataSource.getSettings();
    expect(updated.themePreference, ThemePreference.light);
    expect(updated.accentColor, AccentColorPreference.rose);
    expect(updated.notificationsEnabled, isFalse);
    expect(updated.language, 'en');
  });

  test('serializes every theme preference', () async {
    final dataSource = _inMemoryDataSource();
    addTearDown(() async => (await dataSource.db).close());

    for (final preference in ThemePreference.values) {
      await dataSource.saveSettings(UserSettings(themePreference: preference));
      expect((await dataSource.getSettings()).themePreference, preference);
    }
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
        },
        where: 'id = ?',
        whereArgs: [1],
      );

      final settings = await dataSource.getSettings();
      expect(settings.accentColor, AccentColorPreference.blue);
      expect(settings.themePreference, ThemePreference.system);
      expect(settings.notificationsEnabled, isFalse);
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
        const UserSettings(
          themePreference: ThemePreference.dark,
          accentColor: AccentColorPreference.blue,
          notificationsEnabled: false,
          language: 'fr',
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
}
