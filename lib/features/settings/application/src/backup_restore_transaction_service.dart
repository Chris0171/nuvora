import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/settings/application/backup_document.dart';
import 'package:nuvora/features/settings/application/backup_restore_staging_service.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';

enum BackupApplyOutcome { notCommitted, committed, indeterminate }

/// Reports whether an error occurred before or after a confirmed commit.
final class BackupApplyException implements Exception {
  const BackupApplyException(this.outcome, this.cause);

  final BackupApplyOutcome outcome;
  final Object cause;

  @override
  String toString() => 'Backup application ($outcome): $cause';
}

typedef _Rows = Map<String, List<Map<String, Object?>>>;
typedef _ApplyHook =
    Future<void> Function(String phase, SqliteScopedTransaction transaction);

/// Applies a previously validated staging session. This is not a UI restore.
final class BackupRestoreTransactionService {
  BackupRestoreTransactionService(this._staging)
    : _source = SQLiteTaskDataSource(),
      _hook = null;

  @visibleForTesting
  BackupRestoreTransactionService.forTesting({
    required this._staging,
    required NuvoraDatabase database,
    this._hook,
  }) : _source = SQLiteTaskDataSource(sharedDatabase: database);

  final BackupRestoreStagingService _staging;
  final SQLiteTaskDataSource _source;
  final _ApplyHook? _hook;

  static const _datasetTables = <BackupDatasetName, String>{
    BackupDatasetName.categories: 'categories',
    BackupDatasetName.notes: 'notes',
    BackupDatasetName.tasks: 'tasks',
    BackupDatasetName.reminders: 'reminders',
    BackupDatasetName.settings: 'user_settings',
    BackupDatasetName.analytics: 'analytics_snapshots',
  };
  static const _keys = <String, List<String>>{
    'categories': ['id'],
    'notes': ['id'],
    'tasks': ['id'],
    'reminders': ['id'],
    'user_settings': ['id'],
    'analytics_snapshots': ['id'],
    'reminder_notification_ids': ['reminder_id'],
    'reminder_notification_occurrences': ['reminder_id', 'occurrence_at'],
    'restore_notification_reconciliation': ['id'],
    'nuvora_data_generation': ['id'],
  };
  static const _deleteOrder = <String>[
    'reminder_notification_occurrences',
    'reminder_notification_ids',
    'reminders',
    'tasks',
    'notes',
    'categories',
    'analytics_snapshots',
    'user_settings',
  ];

  /// The caller owns staging preparation and cleanup. The lease stays held
  /// until the transaction, recovery checks and maintenance exit complete.
  Future<BackupStagingResult> apply(String stagingId) async {
    var outcome = BackupApplyOutcome.notCommitted;
    try {
      final result = await _staging.withStaging(stagingId, (session) async {
        try {
          if (session.result.requiresOnboardingDecision) {
            throw StateError('Version 1 requires an onboarding decision');
          }
          final staged = <String, List<Map<String, Object?>>>{};
          for (final entry in _datasetTables.entries) {
            staged[entry.value] = await session.readDataset(entry.key);
          }
          final mappings = await session.readNotificationMappings();
          staged['reminder_notification_ids'] = mappings.reminders;
          staged['reminder_notification_occurrences'] = mappings.occurrences;

          await _source.withDatabase((_) async {});
          final coordinator = SqliteMaintenanceCoordinator.shared;
          await coordinator.enter();
          _Rows? before;
          var transactionStarted = false;
          try {
            await coordinator.run((maintenance) {
              return maintenance.withDatabase(_source, (database) async {
                // sqflite starts non-exclusive transactions with BEGIN IMMEDIATE.
                await database.transaction((transaction) async {
                  transactionStarted = true;
                  await _hook?.call('after-begin', transaction);
                  before = await _readAll(transaction);
                  if ((await transaction.query(
                    'restore_notification_reconciliation',
                  )).isNotEmpty) {
                    throw StateError('Notification reconciliation is pending');
                  }
                  final marker = <String, Object?>{
                    'id': 1,
                    'previous_ids': jsonEncode(
                      await transaction.query('reminder_notification_ids'),
                    ),
                    'previous_occurrences': jsonEncode(
                      await transaction.query(
                        'reminder_notification_occurrences',
                      ),
                    ),
                  };
                  await transaction.insert(
                    'restore_notification_reconciliation',
                    marker,
                  );
                  staged['restore_notification_reconciliation'] = [marker];
                  final generations = await transaction.query(
                    'nuvora_data_generation',
                  );
                  if (generations.length != 1 ||
                      generations.single['id'] != 1 ||
                      generations.single['generation'] is! int) {
                    throw StateError('Invalid data generation');
                  }
                  final generation = generations.single['generation']! as int;
                  if (generation < 0 || generation == 9223372036854775807) {
                    throw StateError('Data generation cannot be incremented');
                  }
                  final nextGeneration = {
                    'id': 1,
                    'generation': generation + 1,
                  };
                  await transaction.update(
                    'nuvora_data_generation',
                    {'generation': generation + 1},
                    where: 'id = ?',
                    whereArgs: [1],
                  );
                  staged['nuvora_data_generation'] = [nextGeneration];
                  for (final table in _deleteOrder) {
                    await transaction.delete(table);
                    await _hook?.call('after-delete:$table', transaction);
                  }
                  for (final table in _keys.keys.where(
                    (table) =>
                        table != 'restore_notification_reconciliation' &&
                        table != 'nuvora_data_generation',
                  )) {
                    for (final row in staged[table]!) {
                      await transaction.insert(table, row);
                    }
                    await _hook?.call('after-insert:$table', transaction);
                  }
                  await _hook?.call('before-verify', transaction);
                  _verify(staged, await _readAll(transaction));
                }, exclusive: false);
              });
            });
            outcome = BackupApplyOutcome.committed;
          } catch (error, stack) {
            try {
              await coordinator.repair((maintenance) async {
                if (!transactionStarted) return;
                await maintenance.withDatabase(_source, (database) async {
                  final original = before;
                  if (original == null) {
                    // No changes were made if the initial snapshot failed.
                    await database.query('tasks', limit: 1);
                  } else {
                    _verify(original, await _readAll(database));
                  }
                });
              });
              await coordinator.exit();
            } catch (recoveryError, recoveryStack) {
              outcome = BackupApplyOutcome.indeterminate;
              Error.throwWithStackTrace(
                BackupApplyException(
                  outcome,
                  StateError(
                    'Application failed ($error); rollback verification or '
                    'maintenance release failed ($recoveryError)',
                  ),
                ),
                recoveryStack,
              );
            }
            Error.throwWithStackTrace(error, stack);
          }
          await coordinator.exit();
          return (result: session.result, error: null, stack: null);
        } catch (error, stack) {
          // Return errors so that withStaging can drain and release its lease.
          return (result: null, error: error, stack: stack);
        }
      });
      if (result.error case final error?) {
        Error.throwWithStackTrace(error, result.stack!);
      }
      return result.result!;
    } on BackupApplyException {
      rethrow;
    } catch (error, stack) {
      Error.throwWithStackTrace(BackupApplyException(outcome, error), stack);
    }
  }

  static Future<_Rows> _readAll(SqliteScopedExecutor database) async => {
    for (final table in _keys.keys) table: await database.query(table),
  };

  static void _verify(_Rows expected, _Rows actual) {
    for (final entry in _keys.entries) {
      String key(Map<String, Object?> row) =>
          jsonEncode([for (final column in entry.value) row[column]]);
      final rows = expected[entry.key]!;
      final byKey = {for (final row in rows) key(row): row};
      final found = actual[entry.key]!;
      if (byKey.length != rows.length || found.length != rows.length) {
        throw StateError('Restored ${entry.key} record count differs');
      }
      for (final row in found) {
        final original = byKey[key(row)];
        if (original == null ||
            row.length != original.length ||
            row.entries.any(
              (column) =>
                  !original.containsKey(column.key) ||
                  original[column.key] != column.value,
            )) {
          throw StateError('Restored ${entry.key} records differ');
        }
      }
    }
  }
}
