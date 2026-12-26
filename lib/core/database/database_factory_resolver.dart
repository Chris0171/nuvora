part of 'sqlite_datasource_base.dart';

/// Resolves the appropriate DatabaseFactory for the current platform.
///
/// - Android/iOS: Uses native sqflite
/// - Desktop (Linux, Windows, macOS): Uses FFI implementation
abstract final class DatabaseFactoryResolver {
  static DatabaseFactory? _cached;

  /// Returns the staging directory without exposing the database factory.
  static Future<String> stagingPath() async => p.join(
    await (await _resolve()).getDatabasesPath(),
    'nuvora_restore_staging',
  );

  static Future<DatabaseFactory> _resolve({DatabaseFactory? injected}) async {
    if (injected != null) {
      return injected;
    }

    if (_cached != null) {
      return _cached!;
    }

    if (Platform.isAndroid || Platform.isIOS) {
      _cached = databaseFactory;
    } else {
      sqfliteFfiInit();
      _cached = databaseFactoryFfi;
    }

    return _cached!;
  }
}
