import 'package:cloud_firestore/cloud_firestore.dart';

class ChecklistItem {
  const ChecklistItem({required this.text, this.done = false});

  final String text;
  final bool done;

  factory ChecklistItem.fromMap(Map<String, dynamic> map) {
    return ChecklistItem(
      text: (map['text'] as String?) ?? '',
      done: (map['done'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() => {'text': text, 'done': done};

  ChecklistItem copyWith({String? text, bool? done}) =>
      ChecklistItem(text: text ?? this.text, done: done ?? this.done);
}

/// Note stored at users/{uid}/notes/{noteId}.
/// colorValue of 0 means no color strip.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.body,
    this.colorValue = 0,
    this.pinned = false,
    this.archived = false,
    this.isChecklist = false,
    this.checklist = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String body;
  final int colorValue;
  final bool pinned;
  final bool archived;
  final bool isChecklist;
  final List<ChecklistItem> checklist;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get previewText {
    if (isChecklist && checklist.isNotEmpty) {
      return checklist.map((c) => '${c.done ? "[x]" : "[ ]"} ${c.text}').join('\n');
    }
    return body;
  }

  factory Note.fromMap(String id, Map<String, dynamic> map) {
    final rawChecklist = map['checklist'];
    final items = rawChecklist is List
        ? rawChecklist
            .whereType<Map>()
            .map((m) => ChecklistItem.fromMap(Map<String, dynamic>.from(m)))
            .toList()
        : const <ChecklistItem>[];

    return Note(
      id: id,
      title: (map['title'] as String?) ?? '',
      body: (map['body'] as String?) ?? '',
      colorValue: (map['colorValue'] as num?)?.toInt() ?? 0,
      pinned: (map['pinned'] as bool?) ?? false,
      archived: (map['archived'] as bool?) ?? false,
      isChecklist: (map['isChecklist'] as bool?) ?? false,
      checklist: items,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    final safeTitle = title.length <= 120 ? title : title.substring(0, 120);
    final safeBody = body.length <= 20000 ? body : body.substring(0, 20000);
    return {
      'title': safeTitle,
      'body': safeBody,
      'colorValue': colorValue,
      'pinned': pinned,
      'archived': archived,
      'isChecklist': isChecklist,
      'checklist': checklist.map((c) => c.toMap()).toList(),
    };
  }

  Note copyWith({
    String? id,
    String? title,
    String? body,
    int? colorValue,
    bool? pinned,
    bool? archived,
    bool? isChecklist,
    List<ChecklistItem>? checklist,
    DateTime? updatedAt,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      colorValue: colorValue ?? this.colorValue,
      pinned: pinned ?? this.pinned,
      archived: archived ?? this.archived,
      isChecklist: isChecklist ?? this.isChecklist,
      checklist: checklist ?? this.checklist,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

DateTime? _parseDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
