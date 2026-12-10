import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:nuvora/features/settings/application/data_export_service.dart';
import 'package:share_plus/share_plus.dart';

enum DataExportShareOutcome { opened, dismissed, unsupported }

abstract interface class DataExportShareService {
  Future<DataExportShareOutcome> share(
    UserDataExport export, {
    Rect? sharePositionOrigin,
  });
}

class SharePlusDataExportShareService implements DataExportShareService {
  @override
  Future<DataExportShareOutcome> share(
    UserDataExport export, {
    Rect? sharePositionOrigin,
  }) async {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.linux ||
            defaultTargetPlatform == TargetPlatform.fuchsia)) {
      return DataExportShareOutcome.unsupported;
    }

    final file = XFile.fromData(
      Uint8List.fromList(utf8.encode(export.content)),
      mimeType: 'application/json',
      name: export.fileName,
    );
    final result = await SharePlus.instance.share(
      ShareParams(
        title: 'Export Nuvora data',
        subject: 'Nuvora data export',
        files: [file],
        fileNameOverrides: [export.fileName],
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return result.status == ShareResultStatus.dismissed
        ? DataExportShareOutcome.dismissed
        : DataExportShareOutcome.opened;
  }
}
