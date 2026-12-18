import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:personal_hub/core/services/reminder_cleanup_service.dart';
import 'package:personal_hub/features/reminders/data/models/reminder.dart';
import 'package:personal_hub/features/reminders/domain/reminder_scheduler_math.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Mirrors Firestore reminders into Android local notifications & ringing alarms.
/// Also implements [ReminderCleanupService] so Sign Out cancels everything cleanly.
class ReminderSchedulerService implements ReminderCleanupService {
  ReminderSchedulerService();

  static const String _channelId = 'personal_hub_reminders';
  static const String _channelName = 'Reminders';
  static const String _channelDesc = 'Scheduled Personal Hub reminders';
  static const String _alarmAudioAsset = 'assets/audio/alarm.wav';

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static final StreamController<AlarmSettings> _ringBroadcast =
      StreamController<AlarmSettings>.broadcast();
  static bool _ringHooked = false;

  /// Safe broadcast stream of ringing alarms (safe across rebuilds & tests).
  Stream<AlarmSettings> get ringStream {
    if (!_ringHooked && !Alarm.ringStream.hasListener) {
      _ringHooked = true;
      Alarm.ringStream.stream.listen(_ringBroadcast.add);
    }
    return _ringBroadcast.stream;
  }

  Future<void> ensureInitialized() async {
    if (_initialized || kIsWeb) return;

    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Fallback to UTC if device timezone lookup fails.
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _notifications.initialize(
      settings: const InitializationSettings(android: androidSettings),
    );

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );
    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    try {
      await Alarm.init(showDebugLogs: false);
    } catch (_) {
      // Ignore Alarm init failures inside headless test environments.
    }

    _initialized = true;
  }

  /// Requests notification + exact alarm permissions when the user creates reminders.
  Future<void> requestPermissions() async {
    if (kIsWeb) return;
    await Permission.notification.request();
    final exactStatus = await Permission.scheduleExactAlarm.status;
    if (exactStatus.isDenied) {
      await Permission.scheduleExactAlarm.request();
    }
  }

  /// Reconciles local scheduled notifications and alarms with the Firestore list.
  Future<void> syncFromFirestore(List<Reminder> reminders) async {
    if (kIsWeb) return;
    await ensureInitialized();

    final now = DateTime.now();
    await _notifications.cancelAllPendingNotifications();
    await Alarm.stopAll();

    for (final reminder in reminders) {
      final next = ReminderSchedulerMath.nextOccurrence(reminder, now);
      if (next == null) continue;
      final id = ReminderSchedulerMath.stableIdFromDocId(reminder.id);

      if (reminder.kind == ReminderKind.alarm) {
        await Alarm.set(
          alarmSettings: AlarmSettings(
            id: id,
            dateTime: next,
            assetAudioPath: _alarmAudioAsset,
            loopAudio: true,
            vibrate: true,
            androidFullScreenIntent: true,
            warningNotificationOnKill: false,
            notificationSettings: NotificationSettings(
              title: reminder.title.isEmpty ? 'Alarm' : reminder.title,
              body: reminder.note.isEmpty ? 'Personal Hub alarm' : reminder.note,
              stopButton: 'Dismiss',
            ),
          ),
        );
      } else {
        final tzDate = tz.TZDateTime.from(next, tz.local);
        await _notifications.zonedSchedule(
          id: id,
          title: reminder.title.isEmpty ? 'Reminder' : reminder.title,
          body: reminder.note.isEmpty ? 'Tap to open Personal Hub' : reminder.note,
          scheduledDate: tzDate,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: reminder.repeat == ReminderRepeat.daily
              ? DateTimeComponents.time
              : null,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              channelDescription: _channelDesc,
              importance: Importance.max,
              priority: Priority.high,
              fullScreenIntent: false,
            ),
          ),
          payload: reminder.id,
        );
      }
    }
  }

  /// Stops the ringing alarm and schedules a one-off snooze without altering Firestore.
  Future<void> snoozeAlarm(
    AlarmSettings ringing, {
    Duration duration = const Duration(minutes: 10),
  }) async {
    await Alarm.stop(ringing.id);
    final snoozeTime = DateTime.now().add(duration);
    await Alarm.set(
      alarmSettings: AlarmSettings(
        id: ringing.id,
        dateTime: snoozeTime,
        assetAudioPath: _alarmAudioAsset,
        loopAudio: true,
        vibrate: true,
        androidFullScreenIntent: true,
        warningNotificationOnKill: false,
        notificationSettings: ringing.notificationSettings,
      ),
    );
  }

  Future<void> dismissAlarm(int id) async {
    await Alarm.stop(id);
  }

  @override
  Future<void> cancelAll() async {
    if (kIsWeb) return;
    try {
      await _notifications.cancelAll();
    } catch (_) {}
    try {
      await Alarm.stopAll();
    } catch (_) {}
  }
}
