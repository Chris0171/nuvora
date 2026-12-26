import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:nuvora/features/settings/application/backup_restore_staging_service.dart';
import 'package:nuvora/features/settings/application/src/backup_restore_transaction_service.dart';
import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('production cannot configure alternate active databases', () {
    expect(() => SQLiteTaskDataSource(), returnsNormally);
    expect(
      () => SQLiteTaskDataSource(databasePath: 'other.db'),
      throwsUnsupportedError,
    );
    expect(
      () => SQLiteTaskDataSource(databaseFactory: databaseFactoryFfi),
      throwsUnsupportedError,
    );
    expect(
      () => SQLiteTaskDataSource(sharedDatabase: NuvoraDatabase.shared),
      throwsUnsupportedError,
    );
    expect(
      () => NuvoraDatabase.forTesting(
        databaseFactory: databaseFactoryFfi,
        databasePath: 'other.db',
      ),
      throwsUnsupportedError,
    );
    expect(
      () => BackupRestoreTransactionService.forTesting(
        staging: BackupRestoreStagingService(),
        database: NuvoraDatabase.shared,
      ),
      throwsUnsupportedError,
    );
  });
}
