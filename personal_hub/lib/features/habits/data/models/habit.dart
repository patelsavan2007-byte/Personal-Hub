import 'package:cloud_firestore/cloud_firestore.dart';

enum HabitType {
  yesno,
  measurable;

  static HabitType fromString(String? value) =>
      value == 'measurable' ? HabitType.measurable : HabitType.yesno;
}

enum TargetKind {
  atLeast,
  atMost;

  static TargetKind fromString(String? value) =>
      value == 'atMost' ? TargetKind.atMost : TargetKind.atLeast;
}

enum HabitLogStatus {
  done,
  missed,
  skipped;

  static HabitLogStatus fromString(String? value, {bool legacyDone = false}) {
    return switch (value) {
      'done' => HabitLogStatus.done,
      'missed' => HabitLogStatus.missed,
      'skipped' => HabitLogStatus.skipped,
      _ => legacyDone ? HabitLogStatus.done : HabitLogStatus.missed,
    };
  }
}

/// Habit definition stored at users/{uid}/habits/{habitId}.
class Habit {
  const Habit({
    required this.id,
    required this.name,
    this.type = HabitType.yesno,
    this.unit = '',
    this.targetValue = 1.0,
    this.targetKind = TargetKind.atLeast,
    this.iconCode = 0xe5ca,
    this.colorValue = 0xFF5AA9F6,
    this.days = const [1, 2, 3, 4, 5, 6, 7],
    this.archived = false,
    this.sortOrder = 0,
    this.note = '',
    this.createdAt,
  });

  final String id;
  final String name;
  final HabitType type;
  final String unit;
  final double targetValue;
  final TargetKind targetKind;
  final int iconCode;
  final int colorValue;
  final List<int> days;
  final bool archived;
  final int sortOrder;
  final String note;
  final DateTime? createdAt;

  bool isScheduledOn(DateTime date) => days.contains(date.weekday);

  bool meetsTarget(double value) {
    if (type == HabitType.yesno) return value > 0;
    return targetKind == TargetKind.atLeast
        ? value >= targetValue
        : value <= targetValue;
  }

  factory Habit.fromMap(String id, Map<String, dynamic> map) {
    final rawDays = map['days'];
    final parsedDays = rawDays is List
        ? rawDays
            .whereType<num>()
            .map((n) => n.toInt())
            .where((d) => d >= 1 && d <= 7)
            .toSet()
            .toList()
        : const [1, 2, 3, 4, 5, 6, 7];
    parsedDays.sort();

    return Habit(
      id: id,
      name: (map['name'] as String?) ?? '',
      type: HabitType.fromString(map['type'] as String?),
      unit: (map['unit'] as String?) ?? '',
      targetValue: (map['targetValue'] as num?)?.toDouble() ?? 1.0,
      targetKind: TargetKind.fromString(map['targetKind'] as String?),
      iconCode: (map['iconCode'] as num?)?.toInt() ?? 0xe5ca,
      colorValue: (map['colorValue'] as num?)?.toInt() ?? 0xFF5AA9F6,
      days: parsedDays.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : parsedDays,
      archived: (map['archived'] as bool?) ?? false,
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
      note: (map['note'] as String?) ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : (map['createdAt'] is String
              ? DateTime.tryParse(map['createdAt'] as String)
              : null),
    );
  }

  Map<String, dynamic> toMap() {
    final safeName = name.trim();
    final safeNote = note.trim();
    final safeUnit = unit.trim();
    return {
      'name': safeName.length <= 120 ? safeName : safeName.substring(0, 120),
      'type': type.name,
      'unit': safeUnit.length <= 40 ? safeUnit : safeUnit.substring(0, 40),
      'targetValue': targetValue,
      'targetKind': targetKind.name,
      'iconCode': iconCode,
      'colorValue': colorValue,
      'days': days,
      'archived': archived,
      'sortOrder': sortOrder,
      'note': safeNote.length <= 500 ? safeNote : safeNote.substring(0, 500),
    };
  }

  Habit copyWith({
    String? id,
    String? name,
    HabitType? type,
    String? unit,
    double? targetValue,
    TargetKind? targetKind,
    int? iconCode,
    int? colorValue,
    List<int>? days,
    bool? archived,
    int? sortOrder,
    String? note,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      unit: unit ?? this.unit,
      targetValue: targetValue ?? this.targetValue,
      targetKind: targetKind ?? this.targetKind,
      iconCode: iconCode ?? this.iconCode,
      colorValue: colorValue ?? this.colorValue,
      days: days ?? this.days,
      archived: archived ?? this.archived,
      sortOrder: sortOrder ?? this.sortOrder,
      note: note ?? this.note,
      createdAt: createdAt,
    );
  }
}

/// Completion log stored at users/{uid}/habitLogs/{habitId}_{yyyyMMdd}.
class HabitLog {
  const HabitLog({
    required this.id,
    required this.habitId,
    required this.dateKey,
    this.status = HabitLogStatus.done,
    this.value,
  });

  final String id;
  final String habitId;
  final String dateKey; // yyyy-MM-dd
  final HabitLogStatus status;
  final double? value; // used for measurable habits

  bool get done => status == HabitLogStatus.done;

  static String docId(String habitId, DateTime localDate) {
    final y = localDate.year.toString().padLeft(4, '0');
    final m = localDate.month.toString().padLeft(2, '0');
    final d = localDate.day.toString().padLeft(2, '0');
    return '${habitId}_$y$m$d';
  }

  factory HabitLog.fromMap(String id, Map<String, dynamic> map) {
    final legacyDone = (map['done'] as bool?) ?? false;
    return HabitLog(
      id: id,
      habitId: (map['habitId'] as String?) ?? '',
      dateKey: (map['dateKey'] as String?) ?? '',
      status: HabitLogStatus.fromString(
        map['status'] as String?,
        legacyDone: legacyDone,
      ),
      value: (map['value'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'habitId': habitId,
      'dateKey': dateKey,
      'done': done,
      'status': status.name,
      if (value != null) 'value': value,
    };
  }
}
