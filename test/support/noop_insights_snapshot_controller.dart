import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/features/insights/application/controllers/insights_snapshot_controller.dart';

class NoopInsightsSnapshotController extends Fake
    implements InsightsSnapshotController {
  @override
  Future<bool> captureDailySnapshot({DateTime? capturedAt}) async => false;
}
