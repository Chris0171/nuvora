import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/settings/application/backup_document.dart';
import 'package:nuvora/features/settings/application/backup_restore_staging_service.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../features/settings/application/backup_document_test.dart' as fixtures;

void main() {
  test('terminate staging worker at requested phase', () async {
    sqfliteFfiInit();
    final root = Directory(Platform.environment['NUVORA_CRASH_ROOT']!);
    final target = Platform.environment['NUVORA_CRASH_PHASE']!;
    final service = BackupRestoreStagingService.forTesting(
      root: root,
      hook: (phase, _) async {
        if (phase == target) {
          File(
            p.join(root.path, 'crash-reached'),
          ).writeAsStringSync(phase, flush: true);
          exit(73);
        }
      },
    );
    final document = const BackupValidator()
        .validate(jsonEncode(fixtures.fixture()))
        .document!;
    final result = await service.prepare(document);
    await service.delete(result.id);
    fail('Crash phase was not reached: $target');
  });
}
