import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:personal_hub/core/services/reminder_cleanup_service.dart';
import 'package:personal_hub/core/services/sound_service.dart';
import 'package:personal_hub/features/reminders/data/models/reminder.dart';
import 'package:personal_hub/features/reminders/domain/reminder_scheduler_math.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Mirrors Firestore reminders into Android local notifications and alarms.
/// Supports notification, ringtone, and alarm kinds with per-sound channels.
class ReminderSchedulerService implements ReminderCleanupService {
  ReminderSchedulerService({SoundService? soundService})
      : _soundService = soundService ?? SoundService();

  static const String _alarmAudioAsset = 'assets/audio/alarm.wav';

  final SoundService _soundService;
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static final StreamController<AlarmSettings> _ringBroadcast =
      StreamController<AlarmSettings>.broadcast();
  static bool _ringHooked = false;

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
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _notifications.initialize(
      settings: const InitializationSettings(android: androidSettings),
    );

    try {
      await Alarm.init(showDebugLogs: false);
    } catch (_) {}

    _initialized = true;
  }

  Future<void> requestPermissions() async {
    if (kIsWeb) return;
    await Permission.notification.request();
    final exactStatus = await Permission.scheduleExactAlarm.status;
    if (exactStatus.isDenied) {
      await Permission.scheduleExactAlarm.request();
    }
  }

  Future<String> _ensureChannelForReminder({
    required String kind,
    required String? soundUri,
    required bool vibrate,
  }) async {
    final channelId = SoundService.channelIdFor(kind, soundUri);
    final androidImpl = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl == null) return channelId;

    final channel = AndroidNotificationChannel(
      channelId,
      kind == 'ringtone' ? 'Ringtone reminders' : 'Reminders',
      description: kind == 'ringtone'
          ? 'Reminders played with a ringtone sound'
          : 'Scheduled Personal Hub reminders',
      importance: Importance.max,
      playSound: true,
      enableVibration: vibrate,
      sound: (soundUri != null && soundUri.trim().isNotEmpty)
          ? UriAndroidNotificationSound(soundUri.trim())
          : null,
    );
    await androidImpl.createNotificationChannel(channel);
    return channelId;
  }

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
        final cachedPath = await _soundService.cacheAlarmSound(
          uri: reminder.soundUri,
          cacheKey: SoundService.channelIdFor('alarm', reminder.soundUri),
        );
        await Alarm.set(
          alarmSettings: AlarmSettings(
            id: id,
            dateTime: next,
            assetAudioPath: cachedPath ?? _alarmAudioAsset,
            loopAudio: true,
            vibrate: reminder.vibrate,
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
        final channelId = await _ensureChannelForReminder(
          kind: reminder.kind.name,
          soundUri: reminder.soundUri,
          vibrate: reminder.vibrate,
        );
        final tzDate = tz.TZDateTime.from(next, tz.local);
        final details = NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            reminder.kind == ReminderKind.ringtone
                ? 'Ringtone reminders'
                : 'Reminders',
            importance: Importance.max,
            priority: Priority.high,
            enableVibration: reminder.vibrate,
            sound: (reminder.soundUri != null &&
                    reminder.soundUri!.trim().isNotEmpty)
                ? UriAndroidNotificationSound(reminder.soundUri!.trim())
                : null,
            fullScreenIntent: reminder.kind == ReminderKind.ringtone,
          ),
        );

        if (reminder.repeat == ReminderRepeat.weekly &&
            reminder.weekdays.length > 1) {
          for (final wd in reminder.weekdays.where((d) => d >= 1 && d <= 7)) {
            final daysAhead = (wd - now.weekday + 7) % 7;
            var candidate = DateTime(
              now.year,
              now.month,
              now.day + daysAhead,
              reminder.dateTime.hour,
              reminder.dateTime.minute,
            );
            if (!candidate.isAfter(now)) {
              candidate = candidate.add(const Duration(days: 7));
            }
            final subId = (id & 0x3ffffff0) + wd;
            await _notifications.zonedSchedule(
              id: subId,
              title: reminder.title.isEmpty ? 'Reminder' : reminder.title,
              body: reminder.note.isEmpty
                  ? 'Tap to open Personal Hub'
                  : reminder.note,
              scheduledDate: tz.TZDateTime.from(candidate, tz.local),
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
              notificationDetails: details,
              payload: reminder.id,
            );
          }
        } else {
          final match = reminder.repeat == ReminderRepeat.daily
              ? DateTimeComponents.time
              : (reminder.repeat == ReminderRepeat.weekly
                  ? DateTimeComponents.dayOfWeekAndTime
                  : null);
          await _notifications.zonedSchedule(
            id: id,
            title: reminder.title.isEmpty ? 'Reminder' : reminder.title,
            body:
                reminder.note.isEmpty ? 'Tap to open Personal Hub' : reminder.note,
            scheduledDate: tzDate,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            matchDateTimeComponents: match,
            notificationDetails: details,
            payload: reminder.id,
          );
        }
      }
    }
  }

  /// Schedules a one-off test reminder 10 seconds from now.
  Future<void> sendTestIn10Seconds(Reminder reminder) async {
    if (kIsWeb) return;
    await ensureInitialized();
    await requestPermissions();
    final fireAt = DateTime.now().add(const Duration(seconds: 10));
    const testId = 999881;

    if (reminder.kind == ReminderKind.alarm) {
      final cachedPath = await _soundService.cacheAlarmSound(
        uri: reminder.soundUri,
        cacheKey: SoundService.channelIdFor('alarm', reminder.soundUri),
      );
      await Alarm.set(
        alarmSettings: AlarmSettings(
          id: testId,
          dateTime: fireAt,
          assetAudioPath: cachedPath ?? _alarmAudioAsset,
          loopAudio: true,
          vibrate: reminder.vibrate,
          androidFullScreenIntent: true,
          warningNotificationOnKill: false,
          notificationSettings: NotificationSettings(
            title: reminder.title.isEmpty ? 'Test alarm' : reminder.title,
            body: '10-second test alert',
            stopButton: 'Dismiss',
          ),
        ),
      );
    } else {
      final channelId = await _ensureChannelForReminder(
        kind: reminder.kind.name,
        soundUri: reminder.soundUri,
        vibrate: reminder.vibrate,
      );
      await _notifications.zonedSchedule(
        id: testId,
        title: reminder.title.isEmpty ? 'Test reminder' : reminder.title,
        body: '10-second test alert',
        scheduledDate: tz.TZDateTime.from(fireAt, tz.local),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            reminder.kind == ReminderKind.ringtone
                ? 'Ringtone reminders'
                : 'Reminders',
            importance: Importance.max,
            priority: Priority.high,
            enableVibration: reminder.vibrate,
            sound: (reminder.soundUri != null &&
                    reminder.soundUri!.trim().isNotEmpty)
                ? UriAndroidNotificationSound(reminder.soundUri!.trim())
                : null,
          ),
        ),
      );
    }
  }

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
        assetAudioPath: ringing.assetAudioPath,
        loopAudio: true,
        vibrate: ringing.vibrate,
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
