import 'package:cloud_firestore/cloud_firestore.dart';

enum ReminderRepeat {
  none,
  daily;

  static ReminderRepeat fromString(String? value) {
    return value == 'daily' ? ReminderRepeat.daily : ReminderRepeat.none;
  }

  String get label => this == ReminderRepeat.daily ? 'Daily' : 'Once';
}

enum ReminderKind {
  notification,
  alarm;

  static ReminderKind fromString(String? value) {
    return value == 'alarm' ? ReminderKind.alarm : ReminderKind.notification;
  }

  String get label => this == ReminderKind.alarm ? 'Alarm' : 'Notification';
}

/// Reminder document stored at `users/{uid}/reminders/{id}`.
class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    required this.note,
    required this.dateTime,
    this.repeat = ReminderRepeat.none,
    this.kind = ReminderKind.notification,
    this.enabled = true,
    this.createdAt,
  });

  final String id;
  final String title;
  final String note;
  final DateTime dateTime;
  final ReminderRepeat repeat;
  final ReminderKind kind;
  final bool enabled;
  final DateTime? createdAt;

  factory Reminder.fromMap(String id, Map<String, dynamic> map) {
    return Reminder(
      id: id,
      title: (map['title'] as String?) ?? '',
      note: (map['note'] as String?) ?? '',
      dateTime: map['dateTime'] is Timestamp
          ? (map['dateTime'] as Timestamp).toDate()
          : DateTime.now().add(const Duration(hours: 1)),
      repeat: ReminderRepeat.fromString(map['repeat'] as String?),
      kind: ReminderKind.fromString(map['kind'] as String?),
      enabled: (map['enabled'] as bool?) ?? true,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    final safeTitle = title.trim();
    final safeNote = note.trim();
    return {
      'title': safeTitle.length <= 120 ? safeTitle : safeTitle.substring(0, 120),
      'note': safeNote.length <= 500 ? safeNote : safeNote.substring(0, 500),
      'dateTime': Timestamp.fromDate(dateTime),
      'repeat': repeat.name,
      'kind': kind.name,
      'enabled': enabled,
    };
  }

  Reminder copyWith({
    String? id,
    String? title,
    String? note,
    DateTime? dateTime,
    ReminderRepeat? repeat,
    ReminderKind? kind,
    bool? enabled,
  }) {
    return Reminder(
      id: id ?? this.id,
      title: title ?? this.title,
      note: note ?? this.note,
      dateTime: dateTime ?? this.dateTime,
      repeat: repeat ?? this.repeat,
      kind: kind ?? this.kind,
      enabled: enabled ?? this.enabled,
      createdAt: createdAt,
    );
  }
}
