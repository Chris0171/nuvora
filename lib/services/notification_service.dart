import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:nuvora/core/errors/app_error.dart';
import 'package:nuvora/core/utils/app_logger.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Service for managing local notifications on Android and iOS.
///
/// Handles initialization, channel configuration, and provides a simple API
/// for showing and scheduling notifications. This service ensures single
/// initialization and proper error handling.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  final AppLogger _log = AppLogger('NotificationService');
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  FlutterLocalNotificationsPlugin get plugin =>
      _flutterLocalNotificationsPlugin;

  bool _isInitialized = false;
  String _language = 'es';
  Future<void> _channelUpdates = Future.value();

  AppLocalizations get _strings =>
      lookupAppLocalizations(Locale(_language == 'en' ? 'en' : 'es'));

  /// Updates only the user-visible channel metadata, not pending alarms.
  Future<void> updateChannelLanguage(String language) async {
    final normalized = language == 'en' ? 'en' : 'es';
    if (_language == normalized) return;
    _language = normalized;
    if (_isInitialized) await _queueChannelUpdate();
  }

  Future<void> _queueChannelUpdate() {
    final update = _channelUpdates.then((_) => _setupAndroidChannel());
    _channelUpdates = update;
    return update;
  }

  /// Returns true if the notification service has been initialized.
  bool get isInitialized => _isInitialized;

  /// Whether pending requests prove durable operating-system alarm state.
  ///
  /// Android's plugin reads a SharedPreferences cache, not AlarmManager.
  /// No equivalent durability guarantee has been established on iOS.
  bool get supportsDurablePendingVerification => false;

  /// Confirms requests against durable operating-system state, if available.
  Future<bool> verifyDurablePendingNotifications({
    required List<PendingNotificationRequest> desired,
    required Set<int> absentIds,
  }) async => false;

  static bool _timeZonesInitialized = false;

  static tz.Location resolveTimeZone(String name) {
    if (!_timeZonesInitialized) {
      tzdata.initializeTimeZones();
      _timeZonesInitialized = true;
    }
    try {
      return tz.getLocation(name);
    } on tz.LocationNotFoundException {
      final match = RegExp(
        r'^(?:GMT|UTC)([+-])(\d{1,2})(?::?(\d{2}))?$',
      ).firstMatch(name);
      if (match == null) rethrow;
      final hours = int.parse(match[2]!);
      final minutes = int.parse(match[3] ?? '0');
      if (hours > 23 || minutes > 59) rethrow;
      final offset =
          (hours * 60 + minutes) * 60000 * (match[1] == '-' ? -1 : 1);
      return tz.Location(name, [], [], [
        tz.TimeZone(offset, isDst: false, abbreviation: name),
      ]);
    }
  }

  Future<String?> currentTimeZone() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return null;
    }
    final name = await const MethodChannel(
      'nuvora/timezone',
    ).invokeMethod<String>('current');
    if (name == null || name.isEmpty) {
      throw const NotificationOperationException(
        'Could not determine the device time zone',
      );
    }
    resolveTimeZone(name);
    return name;
  }

  /// Initializes the notification service.
  ///
  /// Must be called once during app startup, before requesting permissions
  /// or showing notifications.
  ///
  /// Throws [NotificationInitializationException] if initialization fails.
  Future<void> initialize() async {
    if (_isInitialized) {
      _log.debug('NotificationService already initialized, skipping');
      return;
    }

    try {
      _log.info('Initializing NotificationService');

      // Android configuration
      const androidInitializationSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );

      // iOS configuration
      const iosInitializationSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      final initializationSettings = InitializationSettings(
        android: androidInitializationSettings,
        iOS: iosInitializationSettings,
      );

      await _flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _handleNotificationTap,
        onDidReceiveBackgroundNotificationResponse:
            _handleBackgroundNotificationTap,
      );

      // Setup Android notification channel
      final channelLanguage = _language;
      await _queueChannelUpdate();
      _isInitialized = true;
      if (channelLanguage != _language) await _queueChannelUpdate();
      _log.info('NotificationService initialized successfully');
    } catch (e, stackTrace) {
      _log.error('Failed to initialize NotificationService', e, stackTrace);
      throw NotificationInitializationException(
        'Failed to initialize notification service: $e',
      );
    }
  }

  /// Sets up the Android notification channel for reminders.
  ///
  /// Channels are required on Android 8.0+ (API level 26+) to display
  /// notifications to users.
  Future<void> _setupAndroidChannel() async {
    try {
      final androidPlugin = _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      if (androidPlugin == null) {
        _log.debug('AndroidFlutterLocalNotificationsPlugin not available');
        return;
      }

      final strings = _strings;
      final channel = AndroidNotificationChannel(
        'nuvora_reminders_channel',
        strings.remindersTitle,
        description: strings.notificationChannelDescription,
        importance: Importance.high,
        enableVibration: true,
        enableLights: true,
      );

      await androidPlugin.createNotificationChannel(channel);
      _log.info('Android notification channel created: ${channel.id}');
    } catch (e, stackTrace) {
      _log.warning(
        'Failed to setup Android notification channel',
        e,
        stackTrace,
      );
      // Don't throw - channel setup failure should not prevent initialization
    }
  }

  /// Shows an immediate notification.
  ///
  /// [id] unique identifier for the notification
  /// [title] notification title
  /// [body] notification body text
  /// [payload] optional data to pass when notification is tapped
  ///
  /// Throws [NotificationOperationException] if operation fails.
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    _ensureInitialized();

    try {
      _log.debug('Showing notification', {'id': id, 'title': title});

      final strings = _strings;
      final androidNotificationDetails = AndroidNotificationDetails(
        'nuvora_reminders_channel',
        strings.remindersTitle,
        channelDescription: strings.notificationChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
        enableLights: true,
      );

      const iosNotificationDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final platformChannelSpecifics = NotificationDetails(
        android: androidNotificationDetails,
        iOS: iosNotificationDetails,
      );

      await _flutterLocalNotificationsPlugin.show(
        id,
        title,
        body,
        platformChannelSpecifics,
        payload: payload,
      );

      _log.info('Notification shown successfully', {'id': id});
    } catch (e, stackTrace) {
      _log.error('Failed to show notification', e, stackTrace);
      throw NotificationOperationException('Failed to show notification: $e');
    }
  }

  /// Schedules a notification for a future date and time.
  ///
  /// [id] unique identifier for the notification
  /// [title] notification title
  /// [body] notification body text
  /// [scheduledDateTime] when the notification should be shown (in local time)
  /// [payload] optional data to pass when notification is tapped
  ///
  /// The persisted instant is scheduled in UTC so daylight-saving changes do
  /// not change the selected instant. Android may deliver inexact alarms late.
  ///
  /// Throws [NotificationOperationException] if operation fails.
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDateTime,
    String? payload,
  }) async {
    _ensureInitialized();

    try {
      _log.debug('Scheduling notification', {
        'id': id,
        'title': title,
        'scheduledTime': scheduledDateTime.toIso8601String(),
      });

      if (kIsWeb ||
          (defaultTargetPlatform != TargetPlatform.android &&
              defaultTargetPlatform != TargetPlatform.iOS)) {
        throw const NotificationOperationException(
          'Scheduling is unavailable on this platform',
        );
      }
      if (!scheduledDateTime.isAfter(DateTime.now())) {
        throw const NotificationOperationException(
          'Cannot schedule a notification in the past',
        );
      }
      var scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (android == null) {
          throw const NotificationOperationException(
            'Android notification plugin unavailable',
          );
        }
        final exactAllowed = await android.canScheduleExactNotifications();
        if (exactAllowed == null) {
          throw const NotificationOperationException(
            'Could not check exact alarm access',
          );
        }
        if (exactAllowed) {
          scheduleMode = AndroidScheduleMode.exactAllowWhileIdle;
        } else {
          _log.warning(
            'Exact alarms unavailable; notification may be delayed',
            id,
          );
        }
      } else if (_flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >() ==
          null) {
        throw const NotificationOperationException(
          'iOS notification plugin unavailable',
        );
      }
      final strings = _strings;
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          'nuvora_reminders_channel',
          strings.remindersTitle,
          channelDescription: strings.notificationChannelDescription,
          importance: Importance.high,
          priority: Priority.high,
          enableVibration: true,
          enableLights: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );
      final date = tz.TZDateTime.from(scheduledDateTime, tz.UTC);
      Future<void> schedule(AndroidScheduleMode mode) =>
          _flutterLocalNotificationsPlugin.zonedSchedule(
            id,
            title,
            body,
            date,
            details,
            androidScheduleMode: mode,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            payload: payload,
          );
      try {
        await schedule(scheduleMode);
      } on PlatformException catch (error) {
        if (scheduleMode != AndroidScheduleMode.exactAllowWhileIdle ||
            error.code != 'exact_alarms_not_permitted') {
          rethrow;
        }
        _log.warning(
          'Exact alarm access was revoked; using inexact scheduling',
          error,
        );
        await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
      }
    } catch (e, stackTrace) {
      if (e is NotificationOperationException) {
        rethrow;
      }
      _log.error('Failed to schedule notification', e, stackTrace);
      throw NotificationOperationException(
        'Failed to schedule notification: $e',
      );
    }
  }

  /// Cancels a specific notification by its ID.
  ///
  /// [id] the notification ID to cancel
  ///
  /// Throws [NotificationOperationException] if operation fails.
  Future<void> cancelNotification(int id) async {
    _ensureInitialized();

    try {
      _log.debug('Canceling notification', {'id': id});
      await _flutterLocalNotificationsPlugin.cancel(id);
      _log.info('Notification canceled', {'id': id});
    } catch (e, stackTrace) {
      _log.error('Failed to cancel notification', e, stackTrace);
      throw NotificationOperationException('Failed to cancel notification: $e');
    }
  }

  /// Cancels all notifications.
  ///
  /// Throws [NotificationOperationException] if operation fails.
  Future<void> cancelAllNotifications() async {
    _ensureInitialized();

    try {
      _log.debug('Canceling all notifications');
      await _flutterLocalNotificationsPlugin.cancelAll();
      _log.info('All notifications canceled');
    } catch (e, stackTrace) {
      _log.error('Failed to cancel all notifications', e, stackTrace);
      throw NotificationOperationException(
        'Failed to cancel all notifications: $e',
      );
    }
  }

  /// Gets pending notifications.
  ///
  /// Returns a list of pending notifications that have been scheduled
  /// but not yet displayed.
  ///
  /// Throws [NotificationOperationException] if operation fails.
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    _ensureInitialized();

    try {
      _log.debug('Fetching pending notifications');
      return await _flutterLocalNotificationsPlugin
          .pendingNotificationRequests();
    } catch (e, stackTrace) {
      _log.error('Failed to get pending notifications', e, stackTrace);
      throw NotificationOperationException(
        'Failed to get pending notifications: $e',
      );
    }
  }

  /// Handles notification tap callbacks.
  ///
  /// This is invoked when user taps on a foreground notification.
  static void _handleNotificationTap(NotificationResponse response) {
    // TODO: Implement in 7B or later phases when navigation is needed
    // Currently just log the tap event
    final log = AppLogger('NotificationService');
    log.debug('Notification tapped', {
      'id': response.id,
      'payload': response.payload,
    });
  }

  /// Handles background notification tap callbacks.
  ///
  /// This is invoked when user taps on a notification while the app
  /// is in the background.
  @pragma('vm:entry-point')
  static void _handleBackgroundNotificationTap(NotificationResponse response) {
    // TODO: Implement in 7B or later phases when background navigation is needed
    final log = AppLogger('NotificationService');
    log.debug('Background notification tapped', {
      'id': response.id,
      'payload': response.payload,
    });
  }

  /// Throws if service is not initialized.
  void _ensureInitialized() {
    if (!_isInitialized) {
      throw NotificationOperationException(
        'NotificationService not initialized. Call initialize() first.',
      );
    }
  }
}
