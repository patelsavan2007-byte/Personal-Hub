import 'package:cloud_firestore/cloud_firestore.dart';

/// Note stored at `users/{uid}/notes/{noteId}`.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.body,
    required this.colorValue,
    this.pinned = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String body;
  final int colorValue;
  final bool pinned;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Note.fromMap(String id, Map<String, dynamic> map) {
    return Note(
      id: id,
      title: (map['title'] as String?) ?? '',
      body: (map['body'] as String?) ?? '',
      colorValue: (map['colorValue'] as num?)?.toInt() ?? 0xFFD97706,
      pinned: (map['pinned'] as bool?) ?? false,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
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
    };
  }

  Note copyWith({
    String? id,
    String? title,
    String? body,
    int? colorValue,
    bool? pinned,
    DateTime? updatedAt,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      colorValue: colorValue ?? this.colorValue,
      pinned: pinned ?? this.pinned,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
