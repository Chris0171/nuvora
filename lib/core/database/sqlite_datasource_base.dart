import 'dart:async';
import 'dart:io';

import 'package:nuvora/core/database/sqlite_operation_gate.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:nuvora/features/insights/data/datasources/sqlite_analytics_snapshot_datasource.dart';
import 'package:nuvora/features/notes/data/datasources/sqlite_note_datasource.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

part 'database_factory_resolver.dart';
part 'sqlite_scoped_database.dart';
part 'sqlite_maintenance_coordinator.dart';
part 'nuvora_database.dart';

void _requireTestDatabaseConfiguration() {
  if (!kDebugMode ||
      Platform.isAndroid ||
      Platform.isIOS ||
      Platform.environment['FLUTTER_TEST'] != 'true') {
    throw UnsupportedError('SQLite test configuration is unavailable');
  }
}

/// Base class for SQLite datasources handling database lifecycle and factory resolution.
///
/// Subclasses must implement:
/// - [databaseName]: Database filename
/// - [databaseVersion]: Standalone schema version for isolated staging
/// - [tableName]: Primary table name
/// - [onCreateSchema]: Schema definition (CREATE TABLE, indexes)
/// - [onUpgradeSchema]: Migration logic for version upgrades
///
/// Automatically handles:
/// - Platform-aware factory resolution (mobile vs desktop FFI)
/// - Shared production connection and scoped operations
abstract class SqliteDatasourceBase {
  SqliteDatasourceBase({
    @visibleForTesting DatabaseFactory? databaseFactory,
    @visibleForTesting String? databasePath,
    @visibleForTesting NuvoraDatabase? sharedDatabase,
  }) : _injectedFactory = databaseFactory,
       _injectedPath = databasePath,
       _sharedDatabase = sharedDatabase {
    if (databaseFactory != null ||
        databasePath != null ||
        sharedDatabase != null) {
      _requireTestDatabaseConfiguration();
    }
    if (databaseFactory != null &&
        !identical(databaseFactory, databaseFactoryFfi)) {
      throw ArgumentError.value(databaseFactory, 'databaseFactory');
    }
    if (sharedDatabase != null &&
        (databaseFactory != null || databasePath != null)) {
      throw ArgumentError('Cannot combine shared and standalone databases');
    }
  }

  final DatabaseFactory? _injectedFactory;
  final String? _injectedPath;
  final NuvoraDatabase? _sharedDatabase;
  bool get _standalone => _injectedFactory != null || _injectedPath != null;
  NuvoraDatabase get _shared => _sharedDatabase ?? NuvoraDatabase.shared;
  SqliteOperationGate get operationGate => SqliteOperationGate.shared;

  @visibleForTesting
  String? get debugInjectedDatabasePath =>
      _injectedPath ?? _sharedDatabase?._path;

  Database? _database;
  Future<Database>? _openingDatabase;
  DatabaseFactory? _databaseFactory;

  /// Database filename.
  String get databaseName;

  /// Standalone schema version, retained for isolated staging.
  int get databaseVersion;

  /// Primary table name
  String get tableName;

  /// Logger for this datasource
  AppLogger get logger => AppLogger(runtimeType.toString());

  /// Called when database is created for the first time.
  /// Implement to create schema: CREATE TABLE, indexes, etc.
  @protected
  Future<void> onCreateSchema(SqliteSchemaExecutor db, int version);

  /// Called on database upgrade.
  /// Implement to handle migrations between versions.
  @protected
  Future<void> onUpgradeSchema(
    SqliteSchemaExecutor db,
    int oldVersion,
    int newVersion,
  );

  /// Schema callbacks for opening a datasource or an isolated staging copy.
  OpenDatabaseOptions databaseOpenOptions({bool singleInstance = true}) =>
      OpenDatabaseOptions(
        version: databaseVersion,
        singleInstance: singleInstance,
        onCreate: (db, version) => _withSchemaExecutor(
          db,
          (schema) => onCreateSchema(schema, version),
        ),
        onUpgrade: (db, oldVersion, newVersion) => _withSchemaExecutor(
          db,
          (schema) => onUpgradeSchema(schema, oldVersion, newVersion),
        ),
      );

  Future<void> _withSchemaExecutor(
    Database database,
    Future<void> Function(SqliteSchemaExecutor schema) operation,
  ) async {
    Object? failure;
    StackTrace? failureStack;
    final schema = SqliteSchemaExecutor._(database, (error, stack) {
      failure ??= error;
      failureStack ??= stack;
    });
    try {
      await runZoned(
        () => operation(schema),
        zoneValues: {schema._authorizationZoneKey: schema},
      );
    } finally {
      await schema._finish();
    }
    if (failure case final error?) {
      Error.throwWithStackTrace(error, failureStack!);
    }
  }

  /// Capabilities expire when the callback ends; started SQL drains first.
  /// The callback must await all work that may use its scope, including SQL
  /// futures, to keep that work within its lease and observe errors.
  Future<T> withDatabase<T>(
    Future<T> Function(SqliteScopedDatabase database) operation,
  ) {
    return operationGate.run(() async {
      final scope = SqliteScopedDatabase._(await _db);
      try {
        return await runZoned(
          () => operation(scope),
          zoneValues: {scope._authorizationZoneKey: scope},
        );
      } finally {
        await scope._finish();
      }
    });
  }

  @protected
  Future<T> withGenerationRead<T>(
    Future<T> Function(SqliteScopedTransaction database, int generation)
    operation,
  ) => withDatabase(
    (database) => database.transaction((transaction) async {
      final generation = await _dataGeneration(transaction);
      return operation(transaction, generation);
    }, exclusive: false),
  );

  @protected
  Future<T> withGenerationWrite<T>(
    int expectedGeneration,
    Future<T> Function(SqliteScopedTransaction database) operation,
  ) => withDatabase(
    (database) => database.transaction((transaction) async {
      final current = await _dataGeneration(transaction);
      if (current != expectedGeneration) {
        throw StaleDataException(expectedGeneration, current);
      }
      return operation(transaction);
    }, exclusive: false),
  );

  Future<int> _dataGeneration(SqliteScopedExecutor database) async {
    // Standalone module schemas are available only in desktop tests.
    if (_standalone) return 0;
    final rows = await database.query('nuvora_data_generation');
    if (rows.length != 1 ||
        rows.single['id'] != 1 ||
        rows.single['generation'] is! int ||
        (rows.single['generation']! as int) < 0) {
      throw StateError('Invalid data generation');
    }
    return rows.single['generation']! as int;
  }

  /// Lazily opens and caches the database connection.
  /// Handles concurrent access with a race-condition guard.
  Future<Database> get _db async {
    if (!_standalone) return _shared._db;
    if (_database != null) {
      return _database!;
    }

    if (_openingDatabase != null) {
      return _openingDatabase!;
    }

    _openingDatabase = _openDatabase();
    try {
      _database = await _openingDatabase!;
      return _database!;
    } finally {
      _openingDatabase = null;
    }
  }

  Database? get _openedDatabase => _standalone ? _database : _shared._database;

  /// Internal method to resolve DatabaseFactory based on platform.
  Future<DatabaseFactory> get _resolvedFactory async {
    if (_databaseFactory != null) {
      return _databaseFactory!;
    }

    final factory = await DatabaseFactoryResolver._resolve(
      injected: _injectedFactory,
    );
    _databaseFactory = factory;
    return factory;
  }

  /// Opens the database with schema creation/migration.
  Future<Database> _openDatabase() async {
    final factory = await _resolvedFactory;
    final path =
        _injectedPath ?? p.join(await factory.getDatabasesPath(), databaseName);

    logger.info('Opening database', path);

    return factory.openDatabase(path, options: databaseOpenOptions());
  }
}
