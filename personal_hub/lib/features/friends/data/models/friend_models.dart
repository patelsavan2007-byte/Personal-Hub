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
        FriendEntryType.gave => 'To collect',
        FriendEntryType.took => 'To pay',
        FriendEntryType.received => 'They paid me',
        FriendEntryType.paid => 'I paid them',
      };
}

/// Friend profile stored at users/{uid}/friends/{friendId}.
class Friend {
  const Friend({
    required this.id,
    required this.name,
    this.phone = '',
    this.lastActivityAt,
    this.createdAt,
  });

  final String id;
  final String name;
  final String phone;
  final DateTime? lastActivityAt;
  final DateTime? createdAt;

  factory Friend.fromMap(String id, Map<String, dynamic> map) {
    return Friend(
      id: id,
      name: (map['name'] as String?) ?? 'Friend',
      phone: (map['phone'] as String?) ?? '',
      lastActivityAt: _parseDate(map['lastActivityAt']),
      createdAt: _parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    final safeName = name.trim();
    final safePhone = phone.trim();
    return {
      'name': safeName.length <= 120 ? safeName : safeName.substring(0, 120),
      'phone': safePhone.length <= 40 ? safePhone : safePhone.substring(0, 40),
      if (lastActivityAt != null)
        'lastActivityAt': Timestamp.fromDate(lastActivityAt!),
    };
  }

  Friend copyWith({
    String? id,
    String? name,
    String? phone,
    DateTime? lastActivityAt,
  }) {
    return Friend(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      lastActivityAt: lastActivityAt ?? this.lastActivityAt,
      createdAt: createdAt,
    );
  }
}

/// Ledger entry stored at users/{uid}/friendEntries/{entryId}.
/// amountPaise is always positive int paise.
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
      date: _parseDate(map['date']) ?? DateTime.now(),
      createdAt: _parseDate(map['createdAt']),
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

  FriendEntry copyWith({
    String? id,
    String? friendId,
    FriendEntryType? type,
    int? amountPaise,
    String? note,
    DateTime? date,
  }) {
    return FriendEntry(
      id: id ?? this.id,
      friendId: friendId ?? this.friendId,
      type: type ?? this.type,
      amountPaise: amountPaise ?? this.amountPaise,
      note: note ?? this.note,
      date: date ?? this.date,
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
