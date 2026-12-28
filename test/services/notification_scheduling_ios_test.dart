import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nuvora/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  const timeZoneChannel = MethodChannel('nuvora/timezone');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  for (final language in ['es', 'en']) {
    test(
      'schedules unchanged iOS content in $language at the selected UTC instant',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        Map<Object?, Object?>? scheduled;
        messenger.setMockMethodCallHandler(
          timeZoneChannel,
          (_) async => 'Europe/Madrid',
        );
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'initialize') {
            final args = call.arguments as Map;
            expect(args['requestAlertPermission'], isFalse);
            expect(args['requestBadgePermission'], isFalse);
            expect(args['requestSoundPermission'], isFalse);
            return true;
          }
          if (call.method == 'zonedSchedule') {
            scheduled = Map<Object?, Object?>.from(call.arguments as Map);
          }
          return null;
        });
        addTearDown(() {
          messenger.setMockMethodCallHandler(channel, null);
          messenger.setMockMethodCallHandler(timeZoneChannel, null);
          debugDefaultTargetPlatformOverride = null;
        });

        final service = NotificationService();
        await service.updateChannelLanguage(language);
        await service.initialize();
        expect(await service.currentTimeZone(), 'Europe/Madrid');
        final when = DateTime.now().add(const Duration(days: 1));
        await service.scheduleNotification(
          id: 5,
          title: 'Título / Title',
          body: 'Texto del usuario',
          scheduledDateTime: when,
          payload: 'reminder',
        );
        expect(scheduled!['id'], 5);
        expect(scheduled!['title'], 'Título / Title');
        expect(scheduled!['body'], 'Texto del usuario');
        expect(scheduled!['payload'], 'reminder');
        expect(scheduled!['timeZoneName'], 'UTC');
        expect(
          DateTime.parse(
            scheduled!['scheduledDateTimeISO8601']! as String,
          ).toUtc(),
          when.toUtc(),
        );
        expect(scheduled!['matchDateTimeComponents'], isNull);
      },
    );
  }
}
