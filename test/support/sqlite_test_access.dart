import 'package:nuvora/core/database/sqlite_datasource_base.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Direct FFI access for fixture setup, inspection, and cleanup only.
extension SqliteTestAccess on SqliteDatasourceBase {
  Future<Database> get db async {
    final path = debugInjectedDatabasePath;
    if (path == null) {
      throw StateError('Test datasource must use an explicit database path');
    }
    await withDatabase((_) async {});
    return databaseFactoryFfi.openDatabase(path);
  }
}
