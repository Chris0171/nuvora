import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  const timeZoneChannel = MethodChannel('nuvora/timezone');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <Map<Object?, Object?>>[];
  var exactAllowed = true;
  var revokeDuringSchedule = false;
  var timeZone = 'Europe/Madrid';

  setUpAll(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    messenger.setMockMethodCallHandler(timeZoneChannel, (_) async => timeZone);
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'initialize':
          return true;
        case 'canScheduleExactNotifications':
          return exactAllowed;
        case 'zonedSchedule':
          final args = Map<Object?, Object?>.from(call.arguments as Map);
          calls.add(args);
          if (revokeDuringSchedule && calls.length == 1) {
            throw PlatformException(code: 'exact_alarms_not_permitted');
          }
          return null;
        default:
          return null;
      }
    });
    await NotificationService().initialize();
  });

  setUp(() {
    calls.clear();
    exactAllowed = true;
    revokeDuringSchedule = false;
    timeZone = 'Europe/Madrid';
  });

  tearDownAll(() {
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMethodCallHandler(timeZoneChannel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  Future<void> schedule(DateTime when) => NotificationService().scheduleNotification(
    id: 41,
    title: 'Title',
    body: 'Body',
    scheduledDateTime: when,
    payload: 'payload',
  );

  test('validates device time zones including fixed offsets', () async {
    expect(await NotificationService().currentTimeZone(), 'Europe/Madrid');
    timeZone = 'GMT+05:30';
    expect(await NotificationService().currentTimeZone(), timeZone);
    expect(NotificationService.resolveTimeZone(timeZone).timeZone(0).offset, 19800000);
    timeZone = 'invalid-zone';
    await expectLater(NotificationService().currentTimeZone(), throwsException);
  });

  test('schedules the selected instant in UTC with exact mode when available', () async {
    final when = DateTime.now().add(const Duration(days: 3));
    await schedule(when);
    final args = calls.single;
    expect(args['timeZoneName'], 'UTC');
    expect(DateTime.parse(args['scheduledDateTimeISO8601']! as String).toUtc(), when.toUtc());
    expect((args['platformSpecifics']! as Map)['scheduleMode'], 'exactAllowWhileIdle');
    expect(args.containsKey('matchDateTimeComponents'), isFalse);
  });

  test('uses inexact mode when exact scheduling is unavailable', () async {
    exactAllowed = false;
    await schedule(DateTime.now().add(const Duration(hours: 1)));
    expect((calls.single['platformSpecifics']! as Map)['scheduleMode'], 'inexactAllowWhileIdle');
  });

  test('falls back to inexact mode if exact access is revoked during scheduling', () async {
    revokeDuringSchedule = true;
    await schedule(DateTime.now().add(const Duration(hours: 1)));
    expect(calls, hasLength(2));
    expect((calls.last['platformSpecifics']! as Map)['scheduleMode'], 'inexactAllowWhileIdle');
  });

  test('rejects past dates without calling the scheduling plugin', () async {
    await expectLater(
      schedule(DateTime.now().subtract(const Duration(minutes: 1))),
      throwsA(isA<NotificationOperationException>()),
    );
    expect(calls, isEmpty);
  });
}
