import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/insights/data/datasources/sqlite_analytics_snapshot_datasource.dart';
import 'package:nuvora/features/notes/data/datasources/sqlite_note_datasource.dart';
import 'package:nuvora/features/reminders/data/datasources/sqlite_reminder_datasource.dart';
import 'package:nuvora/features/settings/application/backup_document.dart';
import 'package:nuvora/features/settings/data/datasources/sqlite_settings_local_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_category_datasource.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final class BackupStagingException implements Exception {
  const BackupStagingException(this.phase, this.message, [this.cause]);

  final String phase;
  final String message;
  final Object? cause;

  @override
  String toString() =>
      'Staging $phase: $message${cause == null ? '' : ': $cause'}';
}

final class _ConnectionStateUncertain implements Exception {
  const _ConnectionStateUncertain(this.cause);
  final Object cause;

  @override
  String toString() => 'Reference connection state is uncertain: $cause';
}

typedef _StagedNotificationMappings = ({
  List<Map<String, Object?>> reminders,
  List<Map<String, Object?>> occurrences,
});

final class BackupStagingResult {
  const BackupStagingResult._({
    required this.id,
    required this.recordCounts,
    required this.backupVersion,
    required this.warnings,
    required this.notificationMappingsAbsent,
  });

  final String id;
  final Map<BackupDatasetName, int> recordCounts;
  final int backupVersion;
  final List<String> warnings;
  final bool notificationMappingsAbsent;

  bool get isValid => true;
  bool get relationshipsValid => true;
  bool get requiresOnboardingDecision => backupVersion == 1;
  bool get onboardingProgressUnknown => backupVersion == 1;
  bool get analyticsAbsentInBackup => backupVersion == 1;
  Map<BackupDatasetName, bool> get integrity => Map.unmodifiable({
    for (final name in BackupDatasetName.values) name: true,
  });
}

final class BackupStagingEntry {
  const BackupStagingEntry(
    this.id, {
    required this.complete,
    required this.owned,
    this.issue,
  });

  final String id;
  final bool complete;
  final bool owned;
  final String? issue;
}

/// Read-only staging access that expires when its callback ends.
final class BackupStagingSession {
  BackupStagingSession._(this.result, this._service, this._directory);

  final BackupStagingResult result;
  final BackupRestoreStagingService _service;
  final Directory _directory;
  final Object _authorizationZoneKey = Object();
  bool _open = true;
  int _pending = 0;
  Completer<void>? _drained;
  Object? _failure;
  StackTrace? _failureStack;

  Future<List<Map<String, Object?>>> readDataset(BackupDatasetName name) =>
      _read(() => _readDataset(name));

  Future<
    ({
      List<Map<String, Object?>> reminders,
      List<Map<String, Object?>> occurrences,
    })
  >
  readNotificationMappings() => _read(() async {
    final source =
        BackupRestoreStagingService._sources[BackupDatasetName.reminders]!;
    return _service._withFileDatabase(
      _directory,
      source,
      OpenDatabaseOptions(readOnly: true, singleInstance: false),
      (database) async {
        await _service._testHook?.call('read:notificationMappings', _directory);
        Future<List<Map<String, Object?>>> read(String table) async =>
            List.unmodifiable(
              (await database.query(
                table,
              )).map(Map<String, Object?>.unmodifiable),
            );
        return (
          reminders: await read('reminder_notification_ids'),
          occurrences: await read('reminder_notification_occurrences'),
        );
      },
    );
  });

  Future<T> _read<T>(Future<T> Function() operation) {
    if (!_open || _failure != null) {
      throw StateError('Staging session is not active');
    }
    if (!identical(Zone.current[_authorizationZoneKey], this)) {
      throw StateError('Staging session is not authorized');
    }
    if (_pending != 0) {
      throw StateError('A staging read is already in progress');
    }
    _pending++;
    final future = Future<T>.sync(operation);
    future.then<void>(
      (_) => _complete(),
      onError: (Object error, StackTrace stack) {
        _failure ??= error;
        _failureStack ??= stack;
        _complete();
      },
    );
    return future;
  }

  Future<List<Map<String, Object?>>> _readDataset(BackupDatasetName name) {
    final source = BackupRestoreStagingService._sources[name]!;
    return _service._withFileDatabase(
      _directory,
      source,
      OpenDatabaseOptions(readOnly: true, singleInstance: false),
      (database) async {
        await _service._testHook?.call('read:${name.name}', _directory);
        final rows = await database.query(source.tableName);
        return List.unmodifiable(rows.map(Map<String, Object?>.unmodifiable));
      },
    );
  }

  void _complete() {
    _pending--;
    if (_pending == 0) _drained?.complete();
  }

  Future<void> _finish() async {
    _open = false;
    if (_pending != 0) {
      _drained ??= Completer<void>();
      await _drained!.future;
    }
  }
}

/// Isolated backup preparation with lease-scoped read access.
final class BackupRestoreStagingService {
  BackupRestoreStagingService()
    : _testRoot = null,
      _testHook = null,
      _testAfterClose = null,
      _testNativeRoot = false;

  @visibleForTesting
  factory BackupRestoreStagingService.forTesting({
    required Directory root,
    Future<void> Function(String phase, Directory directory)? hook,
    Future<void> Function()? afterClose,
    bool useNativeRoot = false,
  }) {
    if (kReleaseMode || Platform.isAndroid || Platform.isIOS) {
      throw UnsupportedError('Staging test configuration is unavailable');
    }
    return BackupRestoreStagingService._forTesting(
      root,
      hook,
      afterClose,
      useNativeRoot,
    );
  }

  BackupRestoreStagingService._forTesting(
    Directory root,
    Future<void> Function(String phase, Directory directory)? hook,
    Future<void> Function()? afterClose,
    bool useNativeRoot,
  ) : _testRoot = root,
      _testHook = hook,
      _testAfterClose = afterClose,
      _testNativeRoot = useNativeRoot;

  final Directory? _testRoot;
  final Future<void> Function(String, Directory)? _testHook;
  final Future<void> Function()? _testAfterClose;
  final bool _testNativeRoot;
  static final Set<String> _inUse = {};
  static const _ownerFile = 'owner.json';
  static const _readyFile = 'ready.json';
  static const _pendingFile = 'connection-pending.json';
  static const _ownershipFile = 'ownership-uncertain.json';
  static const _magic = 'nuvora-restore-staging-v1';
  static const _sqfliteChannel = MethodChannel('com.tekartik.sqflite');
  static final DatabaseFactory _stagingFactory = createDatabaseFactoryFfi();

  static final Map<BackupDatasetName, SqliteDatasourceBase> _sources = {
    BackupDatasetName.tasks: SQLiteTaskDataSource(),
    BackupDatasetName.categories: SQLiteCategoryDataSource(),
    BackupDatasetName.notes: SQLiteNoteDataSource(),
    BackupDatasetName.reminders: SQLiteReminderDataSource(),
    BackupDatasetName.settings: SQLiteSettingsLocalDataSource(),
    BackupDatasetName.analytics: SQLiteAnalyticsSnapshotDataSource(),
  };

  static String _stagingName(SqliteDatasourceBase source) =>
      'staging_${source.tableName}.db';

  Future<Directory> _root() async {
    if (_testNativeRoot ||
        (_testRoot == null && (Platform.isAndroid || Platform.isIOS))) {
      // Avoid sqflite's mutable Dart factory when locating staging.
      final path = await _sqfliteChannel.invokeMethod<String>(
        'getDatabasesPath',
      );
      if (path == null || path.isEmpty || !p.isAbsolute(path)) {
        throw const BackupStagingException(
          'storage',
          'Native database directory is unavailable',
        );
      }
      return Directory(p.join(path, 'nuvora_restore_staging'));
    }
    if (_testRoot case final root?) return root;
    return Directory(await DatabaseFactoryResolver.stagingPath());
  }

  Future<void> _checkRoot(Directory root) async {
    if (await FileSystemEntity.type(root.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const BackupStagingException(
        'storage',
        'Staging root is not a directory',
      );
    }
  }

  Future<BackupStagingResult> prepare(BackupDocument document) async {
    final checked = const BackupValidator().validate(document.toJson());
    if (checked.document == null ||
        checked.document!.version != document.version) {
      throw BackupStagingException(
        'validation',
        'Invalid backup document',
        checked.error,
      );
    }
    final records = _records(checked.document!);
    final notificationMappings = _notificationRecords(checked.document!);
    _validateRelationships(records);
    final root = await _root();
    await root.create(recursive: true);
    await _checkRoot(root);
    final directory = await root.createTemp('staging-');
    final id = p.basename(directory.path);
    await _testHook?.call('directory-created', directory);
    return _guard(directory, () async {
      try {
        final ownership = File(p.join(directory.path, _ownershipFile));
        await ownership.create(exclusive: true);
        await ownership.writeAsString(_ownerFile, flush: true);
        final owner = File(p.join(directory.path, _ownerFile));
        await owner.create(exclusive: true);
        await _testHook?.call('owner-created', directory);
        await owner.writeAsString(
          jsonEncode({
            'format': _magic,
            'id': id,
            'backup': document.toJson(),
            'onboardingProgressUnknown': document.version == 1,
            'requiresOnboardingDecision': document.version == 1,
          }),
          flush: true,
        );
        await ownership.delete();
        await _testHook?.call('owner-written', directory);
        for (final entry in _sources.entries) {
          final source = entry.value;
          final path = p.join(directory.path, _stagingName(source));
          final ownership = File(p.join(directory.path, _ownershipFile));
          await ownership.create(exclusive: true);
          await ownership.writeAsString(_stagingName(source), flush: true);
          try {
            await _testHook?.call('create:${entry.key.name}', directory);
            await File(path).create(exclusive: true);
            await _testHook?.call('created:${entry.key.name}', directory);
          } catch (_) {
            if (await FileSystemEntity.type(path, followLinks: false) !=
                FileSystemEntityType.notFound) {
              rethrow;
            }
            await ownership.delete();
            rethrow;
          }
          await ownership.delete();
          await _withFileDatabase(
            directory,
            source,
            source.databaseOpenOptions(singleInstance: false),
            (database) async {
              await _testHook?.call('insert:${entry.key.name}', directory);
              await database.transaction((txn) async {
                for (var i = 0; i < records[entry.key]!.length; i++) {
                  await txn.insert(
                    source.tableName,
                    records[entry.key]![i],
                    conflictAlgorithm: ConflictAlgorithm.abort,
                  );
                  if (i == 0) {
                    await _testHook?.call(
                      'inserted:${entry.key.name}',
                      directory,
                    );
                  }
                }
                if (entry.key == BackupDatasetName.reminders) {
                  for (final row in notificationMappings.reminders) {
                    await txn.insert('reminder_notification_ids', row);
                  }
                  for (final row in notificationMappings.occurrences) {
                    await txn.insert('reminder_notification_occurrences', row);
                  }
                }
              });
              await _testHook?.call('validate:${entry.key.name}', directory);
              await _checkDatabase(
                database,
                source,
                records[entry.key]!,
                notificationMappings,
              );
            },
          );
        }
        await _verifyFiles(directory, records, notificationMappings);
        await ownership.create(exclusive: true);
        await ownership.writeAsString(_readyFile, flush: true);
        await _testHook?.call('publish', directory);
        final ready = File(p.join(directory.path, _readyFile));
        await ready.create(exclusive: true);
        await ready.writeAsString(
          jsonEncode({'format': _magic, 'id': id}),
          flush: true,
        );
        await ownership.delete();
        await _testHook?.call('published', directory);
        return _result(id, document, records);
      } catch (error, stack) {
        final closeUncertain = await File(
          p.join(directory.path, _pendingFile),
        ).exists();
        final ownershipUncertain = await File(
          p.join(directory.path, _ownershipFile),
        ).exists();
        if (!closeUncertain && !ownershipUncertain) {
          try {
            await _deleteOwned(directory, id, requireOwner: false);
          } catch (cleanupError) {
            Error.throwWithStackTrace(
              BackupStagingException(
                'cleanup',
                'Preparation failed ($error); cleanup failed',
                cleanupError,
              ),
              stack,
            );
          }
        }
        Error.throwWithStackTrace(
          BackupStagingException(
            'prepare',
            closeUncertain || ownershipUncertain
                ? 'Connection or file ownership is uncertain; files retained in $id'
                : 'Preparation failed',
            error,
          ),
          stack,
        );
      }
    });
  }

  /// Revalidates the files and retains the lease until started reads complete.
  Future<T> withStaging<T>(
    String id,
    Future<T> Function(BackupStagingSession session) operation,
  ) async {
    final directory = await _directory(id);
    var exposed = false;
    return _guard(directory, () async {
      final document = await _readOwner(directory, id);
      if (await File(p.join(directory.path, _pendingFile)).exists() ||
          await File(p.join(directory.path, _ownershipFile)).exists()) {
        throw const BackupStagingException(
          'inspect',
          'Connection state or file ownership is uncertain',
        );
      }
      final ready = await _readJsonFile(
        File(p.join(directory.path, _readyFile)),
      );
      if (ready['format'] != _magic || ready['id'] != id) {
        throw const BackupStagingException('inspect', 'Staging is incomplete');
      }
      final records = _records(document);
      final notificationMappings = _notificationRecords(document);
      _validateRelationships(records);
      await _verifyFiles(directory, records, notificationMappings);
      final session = BackupStagingSession._(
        _result(id, document, records),
        this,
        directory,
      );
      exposed = true;
      late T result;
      Object? operationError;
      StackTrace? operationStack;
      try {
        result = await runZoned(
          () => operation(session),
          zoneValues: {session._authorizationZoneKey: session},
        );
      } catch (error, stack) {
        operationError = error;
        operationStack = stack;
      }
      await session._finish();
      if (operationError != null) {
        if (session._failure != null &&
            !identical(operationError, session._failure)) {
          throw BackupStagingException(
            'session',
            'Operation failed ($operationError); a staging read also failed',
            session._failure,
          );
        }
        Error.throwWithStackTrace(operationError, operationStack!);
      }
      if (session._failure case final failure?) {
        Error.throwWithStackTrace(failure, session._failureStack!);
      }
      return result;
    }, retainOnFailure: () => exposed);
  }

  Future<BackupStagingResult> inspect(String id) =>
      withStaging(id, (session) async => session.result);

  Future<List<BackupStagingEntry>> discover() async {
    final root = await _root();
    if (await FileSystemEntity.type(root.path, followLinks: false) ==
        FileSystemEntityType.notFound) {
      return const [];
    }
    await _checkRoot(root);
    final entries = <BackupStagingEntry>[];
    await for (final entity in root.list(followLinks: false)) {
      final id = p.basename(entity.path);
      if (entity is! Directory || !_validId(id)) continue;
      try {
        await _readOwner(entity, id);
        entries.add(
          BackupStagingEntry(
            id,
            complete:
                await File(p.join(entity.path, _readyFile)).exists() &&
                !await File(p.join(entity.path, _pendingFile)).exists() &&
                !await File(p.join(entity.path, _ownershipFile)).exists(),
            owned: true,
          ),
        );
      } on BackupStagingException catch (error) {
        entries.add(
          BackupStagingEntry(
            id,
            complete: false,
            owned: false,
            issue: error.toString(),
          ),
        );
      }
    }
    return List.unmodifiable(entries);
  }

  Future<void> delete(String id) async {
    final directory = await _directory(id);
    await _guard(directory, () => _deleteOwned(directory, id));
  }

  Future<T> _guard<T>(
    Directory directory,
    Future<T> Function() action, {
    bool Function()? retainOnFailure,
  }) async {
    final key = p.normalize(p.absolute(directory.path));
    if (!_inUse.add(key)) {
      throw const BackupStagingException('lease', 'Staging is already in use');
    }
    final lease = File(
      p.join(directory.parent.path, '.${p.basename(directory.path)}.lease'),
    );
    var acquired = false;
    var completed = false;
    try {
      try {
        await lease.create(exclusive: true);
        acquired = true;
      } on FileSystemException catch (error) {
        throw BackupStagingException(
          'lease',
          'Cannot acquire staging lease',
          error,
        );
      }
      final result = await action();
      completed = true;
      return result;
    } finally {
      try {
        if (acquired && (completed || !(retainOnFailure?.call() ?? false))) {
          await _testHook?.call('release-lease', directory);
          await lease.delete();
        }
      } finally {
        _inUse.remove(key);
      }
    }
  }

  Future<Directory> _directory(String id) async {
    if (!_validId(id)) {
      throw const BackupStagingException('storage', 'Invalid staging ID');
    }
    final root = await _root();
    await _checkRoot(root);
    final directory = Directory(p.join(root.path, id));
    if (await FileSystemEntity.type(directory.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw const BackupStagingException(
        'storage',
        'Staging directory not found',
      );
    }
    return directory;
  }

  static bool _validId(String id) =>
      RegExp(r'^staging-[A-Za-z0-9]+$').hasMatch(id);

  Future<BackupDocument> _readOwner(Directory directory, String id) async {
    final owner = await _readJsonFile(File(p.join(directory.path, _ownerFile)));
    if (owner['format'] != _magic ||
        owner['id'] != id ||
        owner['backup'] is! String) {
      throw const BackupStagingException(
        'inspect',
        'Unrecognized staging owner',
      );
    }
    final validation = const BackupValidator().validate(
      owner['backup'] as String,
    );
    if (validation.document == null) {
      throw BackupStagingException(
        'inspect',
        'Stored backup is invalid',
        validation.error,
      );
    }
    if (owner['onboardingProgressUnknown'] !=
            validation.document!.onboardingProgressAbsent ||
        owner['requiresOnboardingDecision'] !=
            validation.document!.requiresOnboardingDecision) {
      throw const BackupStagingException(
        'inspect',
        'Onboarding compatibility metadata does not match the backup',
      );
    }
    return validation.document!;
  }

  Future<Map<String, dynamic>> _readJsonFile(File file) async {
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const BackupStagingException(
        'inspect',
        'Staging metadata is missing',
      );
    }
    try {
      final result = jsonDecode(await file.readAsString());
      if (result is! Map<String, dynamic>) {
        throw const BackupStagingException(
          'inspect',
          'Invalid staging metadata',
        );
      }
      return result;
    } on FormatException catch (error) {
      throw BackupStagingException(
        'inspect',
        'Invalid staging metadata',
        error,
      );
    }
  }

  Future<void> _deleteOwned(
    Directory directory,
    String id, {
    bool requireOwner = true,
  }) async {
    if (requireOwner) await _readOwner(directory, id);
    if (await File(p.join(directory.path, _pendingFile)).exists() ||
        await File(p.join(directory.path, _ownershipFile)).exists()) {
      throw const BackupStagingException(
        'cleanup',
        'Connection state or file ownership is uncertain; files retained',
      );
    }
    final allowed = <String>{_ownerFile, _readyFile};
    for (final source in _sources.values) {
      allowed.addAll([
        _stagingName(source),
        '${_stagingName(source)}-journal',
        '${_stagingName(source)}-wal',
        '${_stagingName(source)}-shm',
      ]);
    }
    final files = <File>[];
    await for (final entry in directory.list(followLinks: false)) {
      if (entry is! File || !allowed.contains(p.basename(entry.path))) {
        throw BackupStagingException(
          'cleanup',
          'Unexpected staging entry: ${p.basename(entry.path)}',
        );
      }
      files.add(entry);
    }
    files.sort((a, b) {
      int rank(File file) {
        final name = p.basename(file.path);
        if (name == _readyFile) return 0;
        if (name == _ownerFile) return 2;
        return 1;
      }

      return rank(a).compareTo(rank(b));
    });
    for (final file in files) {
      await _testHook?.call('delete:${p.basename(file.path)}', directory);
      await file.delete();
    }
    await directory.delete();
  }

  Future<void> _verifyFiles(
    Directory directory,
    Map<BackupDatasetName, List<Map<String, Object?>>> records,
    _StagedNotificationMappings notificationMappings,
  ) async {
    for (final entry in _sources.entries) {
      final source = entry.value;
      final path = p.join(directory.path, _stagingName(source));
      if (await FileSystemEntity.type(path, followLinks: false) !=
          FileSystemEntityType.file) {
        throw BackupStagingException(
          'inspect',
          'Missing database ${_stagingName(source)}',
        );
      }
      await _withFileDatabase(
        directory,
        source,
        OpenDatabaseOptions(readOnly: true, singleInstance: false),
        (database) => _checkDatabase(
          database,
          source,
          records[entry.key]!,
          notificationMappings,
        ),
      );
    }
  }

  Future<T> _withFileDatabase<T>(
    Directory directory,
    SqliteDatasourceBase source,
    OpenDatabaseOptions options,
    Future<T> Function(Database database) action,
  ) async {
    final path = p.join(directory.path, _stagingName(source));
    await _checkFileIsolation(directory, source);
    final pending = File(p.join(directory.path, _pendingFile));
    if (await FileSystemEntity.type(pending.path, followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw const BackupStagingException(
        'open',
        'Connection state is uncertain',
      );
    }
    await pending.create(exclusive: true);
    await pending.writeAsString(p.basename(path), flush: true);
    Database? database;
    late T result;
    Object? primaryError;
    StackTrace? primaryStack;
    try {
      database = await _stagingFactory.openDatabase(path, options: options);
      result = await action(database);
    } catch (error, stack) {
      primaryError = error;
      primaryStack = stack;
    }
    if (database != null) {
      try {
        await database.close();
        await _testAfterClose?.call();
        if (primaryError is! _ConnectionStateUncertain) {
          await pending.delete();
        }
      } catch (error, stack) {
        Error.throwWithStackTrace(
          BackupStagingException(
            'close',
            primaryError == null
                ? 'Connection state is uncertain'
                : 'Connection state is uncertain after error: $primaryError',
            error,
          ),
          stack,
        );
      }
    }
    if (primaryError != null) {
      Error.throwWithStackTrace(primaryError, primaryStack!);
    }
    return result;
  }

  Future<void> _checkFileIsolation(
    Directory directory,
    SqliteDatasourceBase source,
  ) async {
    const suffixes = ['', '-journal', '-wal', '-shm'];
    final root = await _root();
    await _checkRoot(root);
    final id = p.basename(directory.path);
    if (!_validId(id) ||
        p.normalize(p.absolute(directory.path)) !=
            p.normalize(p.absolute(p.join(root.path, id))) ||
        await FileSystemEntity.type(directory.path, followLinks: false) !=
            FileSystemEntityType.directory) {
      throw const BackupStagingException('open', 'Invalid staging directory');
    }
    final activeDirectory = p.dirname(
      await DatabaseFactoryResolver.stagingPath(),
    );
    final activePaths = <String>[];
    for (final suffix in suffixes) {
      final path = p.join(activeDirectory, '${NuvoraDatabase.filename}$suffix');
      if (await FileSystemEntity.type(path) != FileSystemEntityType.notFound) {
        activePaths.add(await File(path).resolveSymbolicLinks());
      }
    }

    for (final suffix in suffixes) {
      final path = p.join(directory.path, '${_stagingName(source)}$suffix');
      final type = await FileSystemEntity.type(path, followLinks: false);
      if (type == FileSystemEntityType.notFound && suffix.isNotEmpty) continue;
      if (type != FileSystemEntityType.file) {
        throw BackupStagingException('open', 'Invalid staging file: $path');
      }
      for (final activePath in activePaths) {
        if (await FileSystemEntity.identical(path, activePath)) {
          throw BackupStagingException(
            'open',
            'Staging file aliases an active database',
          );
        }
      }
    }
  }

  Future<void> _checkDatabase(
    Database database,
    SqliteDatasourceBase source,
    List<Map<String, Object?>> expected,
    _StagedNotificationMappings notificationMappings,
  ) async {
    final List<Map<String, Object?>> integrity;
    try {
      integrity = await database.rawQuery('PRAGMA integrity_check');
    } on DatabaseException catch (error) {
      throw BackupStagingException(
        'integrity',
        '${_stagingName(source)}: integrity check failed',
        error,
      );
    }
    if (integrity.length != 1 || integrity.single.values.single != 'ok') {
      throw BackupStagingException(
        'integrity',
        '${_stagingName(source)}: $integrity',
      );
    }
    final version = await database.rawQuery('PRAGMA user_version');
    if (version.single.values.single != source.databaseVersion) {
      throw BackupStagingException(
        'schema',
        '${_stagingName(source)}: incompatible version',
      );
    }
    Database reference;
    try {
      reference = await _stagingFactory.openDatabase(
        inMemoryDatabasePath,
        options: source.databaseOpenOptions(singleInstance: false),
      );
    } catch (error, stack) {
      Error.throwWithStackTrace(_ConnectionStateUncertain(error), stack);
    }
    try {
      Future<List<Map<String, Object?>>> schema(Database db) => db.rawQuery(
        "SELECT type, name, tbl_name, sql FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
      );
      if (!_sameRows(await schema(database), await schema(reference))) {
        throw BackupStagingException(
          'schema',
          '${_stagingName(source)}: schema differs from current',
        );
      }
    } finally {
      try {
        await reference.close();
      } catch (error, stack) {
        Error.throwWithStackTrace(_ConnectionStateUncertain(error), stack);
      }
    }
    final actual = await database.query(source.tableName);
    final expectedById = {for (final row in expected) row['id']: row};
    if (actual.length != expected.length ||
        actual.any(
          (row) => !_sameRows([row], [expectedById[row['id']] ?? {}]),
        )) {
      throw BackupStagingException(
        'data',
        '${_stagingName(source)}: records do not match backup',
      );
    }
    if (source is SQLiteReminderDataSource) {
      for (final entry in {
        'reminder_notification_ids': notificationMappings.reminders,
        'reminder_notification_occurrences': notificationMappings.occurrences,
      }.entries) {
        final actual = await database.query(entry.key);
        final expectedRows = entry.value;
        Object? key(Map<String, Object?> row) =>
            entry.key == 'reminder_notification_ids'
            ? row['reminder_id']
            : (row['reminder_id'], row['occurrence_at']);
        final expectedByKey = {for (final row in expectedRows) key(row): row};
        if (actual.length != expectedRows.length ||
            actual.any(
              (row) => !_sameRows([row], [expectedByKey[key(row)] ?? {}]),
            )) {
          throw BackupStagingException('data', '${entry.key}: records differ');
        }
      }
    }
  }

  static bool _sameRows(
    List<Map<String, Object?>> left,
    List<Map<String, Object?>> right,
  ) {
    if (left.length != right.length) return false;
    for (var i = 0; i < left.length; i++) {
      if (left[i].length != right[i].length) return false;
      for (final entry in left[i].entries) {
        if (!right[i].containsKey(entry.key) ||
            right[i][entry.key] != entry.value) {
          return false;
        }
      }
    }
    return true;
  }

  BackupStagingResult _result(
    String id,
    BackupDocument document,
    Map<BackupDatasetName, List<Map<String, Object?>>> records,
  ) => BackupStagingResult._(
    id: id,
    recordCounts: Map.unmodifiable({
      for (final e in records.entries) e.key: e.value.length,
    }),
    backupVersion: document.version,
    notificationMappingsAbsent: document.notificationMappingsAbsent,
    warnings: List.unmodifiable([
      if (document.version == 1) ...[
        'Analytics was absent and is empty',
        'Onboarding progress is unknown; explicit decision required',
      ],
      if (document.notificationMappingsAbsent)
        'Notification mappings were absent; reconciliation is required',
    ]),
  );

  static const Map<BackupDatasetName, Map<String, String>> _fields = {
    BackupDatasetName.tasks: {
      'id': 'id',
      'title': 'title',
      'description': 'description',
      'createdAt': 'created_at',
      'updatedAt': 'updated_at',
      'dueDate': 'due_date',
      'isCompleted': 'is_completed',
      'priority': 'priority',
      'categoryId': 'category_id',
      'repeatType': 'repeat_type',
      'archived': 'archived',
      'deletedAt': 'deleted_at',
    },
    BackupDatasetName.categories: {'id': 'id', 'name': 'name'},
    BackupDatasetName.notes: {
      'id': 'id',
      'title': 'title',
      'content': 'content',
      'createdAt': 'created_at',
      'updatedAt': 'updated_at',
      'isPinned': 'is_pinned',
      'archived': 'archived',
      'deletedAt': 'deleted_at',
    },
    BackupDatasetName.reminders: {
      'id': 'id',
      'title': 'title',
      'description': 'description',
      'scheduledAt': 'scheduled_at',
      'timeZone': 'time_zone',
      'relatedItemId': 'related_item_id',
      'type': 'reminder_type',
      'isActive': 'is_active',
      'createdAt': 'created_at',
      'updatedAt': 'updated_at',
      'archived': 'archived',
      'deletedAt': 'deleted_at',
    },
    BackupDatasetName.settings: {
      'themePreference': 'theme_mode',
      'accentColor': 'accent_color',
      'notificationsEnabled': 'notifications_enabled',
      'language': 'language',
      'hasCompletedOnboarding': 'has_completed_onboarding',
      'primaryGoal': 'primary_goal',
      'customGoal': 'custom_goal',
      'firstWeekStartDate': 'first_week_start_date',
      'dismissedFirstWeekSuggestions': 'dismissed_first_week_suggestions',
      'onboardingStage': 'onboarding_stage',
      'onboardingWelcomePage': 'onboarding_welcome_page',
      'onboardingTaskId': 'onboarding_task_id',
      'onboardingReminderId': 'onboarding_reminder_id',
    },
    BackupDatasetName.analytics: {
      'id': 'id',
      'periodDate': 'period_date',
      'capturedAt': 'captured_at',
      'metricsSchemaVersion': 'metrics_schema_version',
      'totalTasks': 'total_tasks',
      'completedTasks': 'completed_tasks',
      'pendingTasks': 'pending_tasks',
      'completionRate': 'completion_rate',
      'productivityScore': 'productivity_score',
      'completedThisWeek': 'completed_this_week',
      'createdNotesThisWeek': 'created_notes_this_week',
      'weeklyProductivity': 'weekly_productivity',
      'totalNotes': 'total_notes',
      'totalReminders': 'total_reminders',
      'activeReminders': 'active_reminders',
      'inactiveReminders': 'inactive_reminders',
    },
  };

  static const _timestamps = {
    'createdAt',
    'updatedAt',
    'dueDate',
    'deletedAt',
    'scheduledAt',
    'capturedAt',
  };
  static const _v1Unknown = {
    'onboardingStage': 'notStarted',
    'onboardingWelcomePage': 0,
    'onboardingTaskId': null,
    'onboardingReminderId': null,
  };

  static _StagedNotificationMappings _notificationRecords(
    BackupDocument document,
  ) {
    final data = document.toMap()['data'] as Map<String, dynamic>;
    final mappings = data['notificationMappings'] as Map<String, dynamic>?;
    if (mappings == null) {
      return (reminders: const [], occurrences: const []);
    }
    return (
      reminders: [
        for (final item in mappings['reminders'] as List)
          {
            'reminder_id': (item as Map<String, dynamic>)['reminderId'],
            'notification_id': item['notificationId'],
          },
      ],
      occurrences: [
        for (final item in mappings['occurrences'] as List)
          {
            'reminder_id': (item as Map<String, dynamic>)['reminderId'],
            'occurrence_at': item['occurrenceAtMillis'],
            'notification_id': item['notificationId'],
          },
      ],
    );
  }

  static Map<BackupDatasetName, List<Map<String, Object?>>> _records(
    BackupDocument document,
  ) {
    final result = <BackupDatasetName, List<Map<String, Object?>>>{};
    for (final dataset in BackupDatasetName.values) {
      final input = document.dataset(dataset)?.records ?? const [];
      result[dataset] = [
        for (final record in input)
          {
            if (dataset == BackupDatasetName.settings) 'id': 1,
            for (final field in _fields[dataset]!.entries)
              field.value: _value(
                field.key,
                record.containsKey(field.key)
                    ? record[field.key]
                    : document.version == 1 &&
                          dataset == BackupDatasetName.settings
                    ? _v1Unknown[field.key]
                    : throw BackupStagingException(
                        'validation',
                        'Missing ${field.key}',
                      ),
              ),
          },
      ];
    }
    return result;
  }

  static Object? _value(String key, Object? value) {
    if (value is bool) return value ? 1 : 0;
    if (_timestamps.contains(key) && value != null) {
      final timestamp = DateTime.parse(value as String);
      if (timestamp.microsecondsSinceEpoch % 1000 != 0) {
        throw BackupStagingException(
          'validation',
          '$key has sub-millisecond precision',
        );
      }
      return timestamp.millisecondsSinceEpoch;
    }
    return value;
  }

  static void _validateRelationships(
    Map<BackupDatasetName, List<Map<String, Object?>>> records,
  ) {
    final tasks = {
      for (final row in records[BackupDatasetName.tasks]!) row['id'],
    };
    final notes = {
      for (final row in records[BackupDatasetName.notes]!) row['id'],
    };
    final categories = {
      for (final row in records[BackupDatasetName.categories]!) row['id'],
    };
    for (final row in records[BackupDatasetName.tasks]!) {
      if (row['category_id'] != null &&
          !categories.contains(row['category_id'])) {
        throw BackupStagingException(
          'relationships',
          'Task ${row['id']} has no category',
        );
      }
    }
    for (final row in records[BackupDatasetName.reminders]!) {
      final linked = row['related_item_id'];
      if (linked != null &&
          !tasks.contains(linked) &&
          !notes.contains(linked)) {
        throw BackupStagingException(
          'relationships',
          'Reminder ${row['id']} has no related task or note',
        );
      }
    }
  }
}
