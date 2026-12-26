import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nuvora/features/settings/application/backup_document.dart';

final backupFilePickerProvider = Provider<Future<String?> Function()>((ref) {
  return () async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'JSON',
          extensions: ['json'],
          mimeTypes: ['application/json'],
          uniformTypeIdentifiers: ['public.json'],
        ),
      ],
    );
    if (file == null) return null;
    final builder = BytesBuilder(copy: false);
    var size = 0;
    await for (final chunk in file.openRead()) {
      size += chunk.length;
      if (size > BackupValidator.maxBytes) {
        throw const FormatException('Backup exceeds the size limit');
      }
      builder.add(chunk);
    }
    return utf8.decode(builder.takeBytes());
  };
});
