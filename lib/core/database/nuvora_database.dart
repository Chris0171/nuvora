part of 'sqlite_datasource_base.dart';

/// One connection per isolate, shared by all production datasources.
final class NuvoraDatabase {
  NuvoraDatabase._({this._factory, this._path});

  @visibleForTesting
  factory NuvoraDatabase.forTesting({
    required DatabaseFactory databaseFactory,
    required String databasePath,
  }) {
    _requireTestDatabaseConfiguration();
    if (!identical(databaseFactory, databaseFactoryFfi)) {
      throw ArgumentError.value(databaseFactory, 'databaseFactory');
    }
    return NuvoraDatabase._(factory: databaseFactory, path: databasePath);
  }

  static final NuvoraDatabase shared = NuvoraDatabase._();
  static const String filename = 'nuvora.db';
  static const int schemaVersion = 3;

  final DatabaseFactory? _factory;
  final String? _path;
  Database? _database;
  Future<Database>? _opening;

  Future<void> initialize() => SqliteOperationGate.shared.run(() async {
    final database = await _db;
    final foreignKeys = await database.rawQuery('PRAGMA foreign_keys');
    if (foreignKeys.single.values.single != 1) {
      throw StateError('SQLite foreign keys are not enabled');
    }
    await database.rawQuery('SELECT 1');
  });

  Future<Database> get _db async {
    final database = _database;
    if (database != null && database.isOpen) return database;
    final opening = _opening;
    if (opening != null) return opening;
    final future = _open();
    _opening = future;
    try {
      return _database = await future;
    } finally {
      _opening = null;
    }
  }

  Future<Database> _open() async {
    final factory = _factory ?? await DatabaseFactoryResolver._resolve();
    final path = _path ?? p.join(await factory.getDatabasesPath(), filename);
    const AppLogger('NuvoraDatabase').info('Opening database', path);
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
          final foreignKeys = await db.rawQuery('PRAGMA foreign_keys');
          if (foreignKeys.single.values.single != 1) {
            throw StateError('SQLite foreign keys are not enabled');
          }
        },
        onCreate: (db, _) async {
          final sources = <SqliteDatasourceBase>[
            SQLiteTaskDataSource(),
            SQLiteCategoryDataSource(),
            SQLiteNoteDataSource(),
            SQLiteReminderDataSource(),
            SQLiteSettingsLocalDataSource(),
            SQLiteAnalyticsSnapshotDataSource(),
          ];
          for (final source in sources) {
            await source.databaseOpenOptions().onCreate!(
              db,
              source.databaseVersion,
            );
          }
          await _createRestoreReconciliationTable(db);
          await _createDataGenerationTable(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 1 || newVersion != 3 || oldVersion >= 3) {
            throw StateError(
              'No unified schema migration from $oldVersion to $newVersion',
            );
          }
          if (oldVersion == 1) {
            await _createRestoreReconciliationTable(db);
          }
          await _createDataGenerationTable(db);
        },
        onDowngrade: (db, oldVersion, newVersion) {
          throw StateError(
            'Unsupported unified schema downgrade from $oldVersion to $newVersion',
          );
        },
      ),
    );
  }

  static Future<void> _createRestoreReconciliationTable(Database db) =>
      db.execute('''
        CREATE TABLE restore_notification_reconciliation (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          previous_ids TEXT NOT NULL,
          previous_occurrences TEXT NOT NULL
        )
      ''');

  static Future<void> _createDataGenerationTable(Database db) async {
    await db.execute('''
      CREATE TABLE nuvora_data_generation (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        generation INTEGER NOT NULL CHECK (generation >= 0)
      )
    ''');
    await db.insert('nuvora_data_generation', {'id': 1, 'generation': 0});
  }

  /// Drains this isolate's operations before closing its shared connection.
  Future<void> close() async {
    final coordinator = SqliteMaintenanceCoordinator.shared;
    await coordinator.enter();
    await coordinator.run((_) async {
      final database = _database;
      if (database != null) await database.close();
      _database = null;
    });
    await coordinator.exit();
  }
}
