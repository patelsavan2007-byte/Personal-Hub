import 'package:cloud_firestore/cloud_firestore.dart';

enum FriendEntryType {
  gave,
  took,
  received,
  paid;

  static FriendEntryType fromString(String? value) {
    return switch (value) {
      'took' => FriendEntryType.took,
      'received' => FriendEntryType.received,
      'paid' => FriendEntryType.paid,
      _ => FriendEntryType.gave,
    };
  }

  String get label => switch (this) {
        FriendEntryType.gave => 'I gave',
        FriendEntryType.took => 'I took',
        FriendEntryType.received => 'They paid me',
        FriendEntryType.paid => 'I paid them',
      };
}

/// Friend profile stored at `users/{uid}/friends/{friendId}`.
class Friend {
  const Friend({
    required this.id,
    required this.name,
    this.createdAt,
  });

  final String id;
  final String name;
  final DateTime? createdAt;

  factory Friend.fromMap(String id, Map<String, dynamic> map) {
    return Friend(
      id: id,
      name: (map['name'] as String?) ?? 'Friend',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    final safeName = name.trim();
    return {
      'name': safeName.length <= 120 ? safeName : safeName.substring(0, 120),
    };
  }
}

/// Ledger entry stored at `users/{uid}/friendEntries/{entryId}`.
/// `amountPaise` is always positive int paise.
class FriendEntry {
  const FriendEntry({
    required this.id,
    required this.friendId,
    required this.type,
    required this.amountPaise,
    required this.note,
    required this.date,
    this.createdAt,
  });

  final String id;
  final String friendId;
  final FriendEntryType type;
  final int amountPaise;
  final String note;
  final DateTime date;
  final DateTime? createdAt;

  factory FriendEntry.fromMap(String id, Map<String, dynamic> map) {
    return FriendEntry(
      id: id,
      friendId: (map['friendId'] as String?) ?? '',
      type: FriendEntryType.fromString(map['type'] as String?),
      amountPaise: (map['amountPaise'] as num?)?.toInt() ?? 0,
      note: (map['note'] as String?) ?? '',
      date: map['date'] is Timestamp
          ? (map['date'] as Timestamp).toDate()
          : DateTime.now(),
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    final safeNote = note.trim();
    return {
      'friendId': friendId,
      'type': type.name,
      'amountPaise': amountPaise,
      'note': safeNote.length <= 500 ? safeNote : safeNote.substring(0, 500),
      'date': Timestamp.fromDate(date),
    };
  }
}
