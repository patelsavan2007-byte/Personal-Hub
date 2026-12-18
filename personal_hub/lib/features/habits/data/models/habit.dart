import 'package:cloud_firestore/cloud_firestore.dart';

/// Habit definition stored at `users/{uid}/habits/{habitId}`.
/// `days` uses Dart weekday numbers: 1=Mon ... 7=Sun. All 7 = every day.
class Habit {
  const Habit({
    required this.id,
    required this.name,
    required this.iconCode,
    required this.colorValue,
    required this.days,
    this.archived = false,
    this.createdAt,
  });

  final String id;
  final String name;
  final int iconCode;
  final int colorValue;
  final List<int> days;
  final bool archived;
  final DateTime? createdAt;

  bool isScheduledOn(DateTime date) => days.contains(date.weekday);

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
      iconCode: (map['iconCode'] as num?)?.toInt() ?? 0xe156,
      colorValue: (map['colorValue'] as num?)?.toInt() ?? 0xFF0D9488,
      days: parsedDays.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : parsedDays,
      archived: (map['archived'] as bool?) ?? false,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'iconCode': iconCode,
      'colorValue': colorValue,
      'days': days,
      'archived': archived,
    };
  }

  Habit copyWith({
    String? name,
    int? iconCode,
    int? colorValue,
    List<int>? days,
    bool? archived,
  }) {
    return Habit(
      id: id,
      name: name ?? this.name,
      iconCode: iconCode ?? this.iconCode,
      colorValue: colorValue ?? this.colorValue,
      days: days ?? this.days,
      archived: archived ?? this.archived,
      createdAt: createdAt,
    );
  }
}

/// Completion log stored at `users/{uid}/habitLogs/{habitId}_{yyyyMMdd}`.
class HabitLog {
  const HabitLog({
    required this.id,
    required this.habitId,
    required this.dateKey,
    required this.done,
  });

  final String id;
  final String habitId;
  final String dateKey; // "yyyy-MM-dd"
  final bool done;

  static String docId(String habitId, DateTime localDate) {
    final y = localDate.year.toString().padLeft(4, '0');
    final m = localDate.month.toString().padLeft(2, '0');
    final d = localDate.day.toString().padLeft(2, '0');
    return '${habitId}_$y$m$d';
  }

  factory HabitLog.fromMap(String id, Map<String, dynamic> map) {
    return HabitLog(
      id: id,
      habitId: (map['habitId'] as String?) ?? '',
      dateKey: (map['dateKey'] as String?) ?? '',
      done: (map['done'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'habitId': habitId,
      'dateKey': dateKey,
      'done': done,
    };
  }
}
