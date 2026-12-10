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

    expect(settings.darkMode, isFalse);
    expect(settings.notificationsEnabled, isTrue);
    expect(settings.language, 'en');
  });

  test('saves and updates all preference values', () async {
    final dataSource = _inMemoryDataSource();
    addTearDown(() async => (await dataSource.db).close());
    const saved = UserSettings(
      darkMode: true,
      notificationsEnabled: false,
      language: 'es',
    );

    await dataSource.saveSettings(saved);
    final restored = await dataSource.getSettings();
    expect(restored.darkMode, isTrue);
    expect(restored.notificationsEnabled, isFalse);
    expect(restored.language, 'es');

    await dataSource.saveSettings(
      restored.copyWith(darkMode: false, language: 'en'),
    );
    final updated = await dataSource.getSettings();
    expect(updated.darkMode, isFalse);
    expect(updated.notificationsEnabled, isFalse);
    expect(updated.language, 'en');
  });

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
          darkMode: true,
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
      expect(restored.darkMode, isTrue);
      expect(restored.notificationsEnabled, isFalse);
      expect(restored.language, 'fr');
      await (await reopened.db).close();
    } finally {
      await databaseFactoryFfi.deleteDatabase(databasePath);
      await directory.delete(recursive: true);
    }
  });
}
