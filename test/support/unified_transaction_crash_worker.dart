import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> main() async {
  sqfliteFfiInit();
  final path = Platform.environment['NUVORA_TRANSACTION_DB']!;
  final marker = File(Platform.environment['NUVORA_TRANSACTION_MARKER']!);
  final database = await databaseFactoryFfi.openDatabase(
    path,
    options: OpenDatabaseOptions(singleInstance: false),
  );
  if (Platform.environment['NUVORA_TRANSACTION_MODE'] == 'after-commit') {
    await database.transaction((transaction) async {
      await transaction.delete('categories');
      await transaction.insert('categories', {
        'id': 'restored',
        'name': 'Restored',
      });
      await transaction.insert('restore_notification_reconciliation', {
        'id': 1,
        'previous_ids': '[]',
        'previous_occurrences': '[]',
      });
    });
    await marker.writeAsString('committed', flush: true);
    exit(74);
  }
  await database.transaction((transaction) async {
    await transaction.delete('categories');
    await transaction.insert('categories', {
      'id': 'uncommitted',
      'name': 'Uncommitted',
    });
    await marker.writeAsString('transaction-started', flush: true);
    exit(73);
  });
}
