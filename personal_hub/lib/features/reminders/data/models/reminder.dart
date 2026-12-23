import 'package:cloud_firestore/cloud_firestore.dart';

enum ReminderRepeat {
  none,
  daily,
  weekly;

  static ReminderRepeat fromString(String? value) {
    return switch (value) {
      'daily' => ReminderRepeat.daily,
      'weekly' => ReminderRepeat.weekly,
      _ => ReminderRepeat.none,
    };
  }

  String get label => switch (this) {
        ReminderRepeat.none => 'None',
        ReminderRepeat.daily => 'Daily',
        ReminderRepeat.weekly => 'Weekly',
      };
}

enum ReminderKind {
  notification,
  ringtone,
  alarm;

  static ReminderKind fromString(String? value) {
    return switch (value) {
      'ringtone' => ReminderKind.ringtone,
      'alarm' => ReminderKind.alarm,
      _ => ReminderKind.notification,
    };
  }

  String get label => switch (this) {
        ReminderKind.notification => 'Notification',
        ReminderKind.ringtone => 'Ringtone',
        ReminderKind.alarm => 'Alarm',
      };
}

/// Reminder document stored at users/{uid}/reminders/{id}.
class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    required this.note,
    required this.dateTime,
    this.repeat = ReminderRepeat.none,
    this.weekdays = const [],
    this.kind = ReminderKind.notification,
    this.soundUri,
    this.soundLabel = 'System default',
    this.vibrate = true,
    this.snoozeMinutes = 10,
    this.enabled = true,
    this.linkedHabitId,
    this.createdAt,
  });

  final String id;
  final String title;
  final String note;
  final DateTime dateTime;
  final ReminderRepeat repeat;
  final List<int> weekdays; // 1=Mon..7=Sun for weekly repeat
  final ReminderKind kind;
  final String? soundUri;
  final String soundLabel;
  final bool vibrate;
  final int snoozeMinutes;
  final bool enabled;
  final String? linkedHabitId;
  final DateTime? createdAt;

  factory Reminder.fromMap(String id, Map<String, dynamic> map) {
    final rawDays = map['weekdays'];
    final parsedDays = rawDays is List
        ? rawDays
            .whereType<num>()
            .map((e) => e.toInt())
            .where((d) => d >= 1 && d <= 7)
            .toSet()
            .toList()
        : const <int>[];
    parsedDays.sort();

    final snooze = (map['snoozeMinutes'] as num?)?.toInt() ?? 10;

    return Reminder(
      id: id,
      title: (map['title'] as String?) ?? '',
      note: (map['note'] as String?) ?? '',
      dateTime: _parseDate(map['dateTime']) ??
          DateTime.now().add(const Duration(hours: 1)),
      repeat: ReminderRepeat.fromString(map['repeat'] as String?),
      weekdays: parsedDays,
      kind: ReminderKind.fromString(map['kind'] as String?),
      soundUri: map['soundUri'] as String?,
      soundLabel: (map['soundLabel'] as String?) ?? 'System default',
      vibrate: (map['vibrate'] as bool?) ?? true,
      snoozeMinutes: const [5, 10, 15, 30].contains(snooze) ? snooze : 10,
      enabled: (map['enabled'] as bool?) ?? true,
      linkedHabitId: map['linkedHabitId'] as String?,
      createdAt: _parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    final safeTitle = title.trim();
    final safeNote = note.trim();
    final safeSoundUri = soundUri != null && soundUri!.length > 500
        ? soundUri!.substring(0, 500)
        : soundUri;
    final safeSoundLabel = soundLabel.trim();

    return {
      'title': safeTitle.length <= 120 ? safeTitle : safeTitle.substring(0, 120),
      'note': safeNote.length <= 500 ? safeNote : safeNote.substring(0, 500),
      'dateTime': Timestamp.fromDate(dateTime),
      'repeat': repeat.name,
      'weekdays': weekdays,
      'kind': kind.name,
      'soundUri': safeSoundUri,
      'soundLabel': safeSoundLabel.isEmpty
          ? 'System default'
          : (safeSoundLabel.length <= 120
              ? safeSoundLabel
              : safeSoundLabel.substring(0, 120)),
      'vibrate': vibrate,
      'snoozeMinutes': snoozeMinutes,
      'enabled': enabled,
      if (linkedHabitId != null) 'linkedHabitId': linkedHabitId,
    };
  }

  Reminder copyWith({
    String? id,
    String? title,
    String? note,
    DateTime? dateTime,
    ReminderRepeat? repeat,
    List<int>? weekdays,
    ReminderKind? kind,
    String? soundUri,
    bool clearSoundUri = false,
    String? soundLabel,
    bool? vibrate,
    int? snoozeMinutes,
    bool? enabled,
    String? linkedHabitId,
  }) {
    return Reminder(
      id: id ?? this.id,
      title: title ?? this.title,
      note: note ?? this.note,
      dateTime: dateTime ?? this.dateTime,
      repeat: repeat ?? this.repeat,
      weekdays: weekdays ?? this.weekdays,
      kind: kind ?? this.kind,
      soundUri: clearSoundUri ? null : (soundUri ?? this.soundUri),
      soundLabel: soundLabel ?? this.soundLabel,
      vibrate: vibrate ?? this.vibrate,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      enabled: enabled ?? this.enabled,
      linkedHabitId: linkedHabitId ?? this.linkedHabitId,
      createdAt: createdAt,
    );
  }
}

DateTime? _parseDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
