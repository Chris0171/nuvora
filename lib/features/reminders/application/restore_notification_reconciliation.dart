import 'dart:convert';

import 'package:nuvora/features/tasks/data/datasources/sqlite_task_datasource.dart';

typedef PreviousNotification = ({String reminderId, int? occurrenceAt});

final class PendingRestoreNotifications {
  const PendingRestoreNotifications(this.previousIds, this.previousOccurrences);

  final String previousIds;
  final String previousOccurrences;

  Map<int, PreviousNotification> get previous {
    final result = <int, PreviousNotification>{};
    void read(String encoded, {required bool occurrences}) {
      final rows = jsonDecode(encoded);
      if (rows is! List) throw const FormatException('Invalid restore marker');
      for (final item in rows) {
        if (item is! Map ||
            item['reminder_id'] is! String ||
            item['notification_id'] is! int ||
            (occurrences && item['occurrence_at'] is! int)) {
          throw const FormatException('Invalid restore notification mapping');
        }
        final id = item['notification_id'] as int;
        if (result.containsKey(id)) {
          throw const FormatException('Duplicate restore notification ID');
        }
        result[id] = (
          reminderId: item['reminder_id'] as String,
          occurrenceAt: occurrences ? item['occurrence_at'] as int : null,
        );
      }
    }

    read(previousIds, occurrences: false);
    read(previousOccurrences, occurrences: true);
    return result;
  }
}

final class RestoreNotificationReconciliation {
  RestoreNotificationReconciliation(this._source);

  final SQLiteTaskDataSource _source;

  Future<PendingRestoreNotifications?> pending() => _source.withDatabase((
    database,
  ) async {
    final rows = await database.query('restore_notification_reconciliation');
    if (rows.isEmpty) return null;
    final row = rows.single;
    return PendingRestoreNotifications(
      row['previous_ids']! as String,
      row['previous_occurrences']! as String,
    );
  });

  Future<void> complete(PendingRestoreNotifications marker) =>
      _source.withDatabase((database) async {
        final deleted = await database.delete(
          'restore_notification_reconciliation',
          where: 'id = ? AND previous_ids = ? AND previous_occurrences = ?',
          whereArgs: [1, marker.previousIds, marker.previousOccurrences],
        );
        if (deleted != 1) {
          throw StateError('Restore reconciliation marker changed');
        }
      });
}
