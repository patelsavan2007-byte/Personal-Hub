import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType {
  expense,
  income;

  static TransactionType fromString(String? value) {
    return value == 'income' ? TransactionType.income : TransactionType.expense;
  }
}

/// Category stored at `users/{uid}/categories/{id}`.
class MoneyCategory {
  const MoneyCategory({
    required this.id,
    required this.name,
    required this.iconCode,
    required this.colorValue,
    required this.type,
  });

  final String id;
  final String name;
  final int iconCode;
  final int colorValue;
  final TransactionType type;

  factory MoneyCategory.fromMap(String id, Map<String, dynamic> map) {
    return MoneyCategory(
      id: id,
      name: (map['name'] as String?) ?? 'Other',
      iconCode: (map['iconCode'] as num?)?.toInt() ?? 0xe156,
      colorValue: (map['colorValue'] as num?)?.toInt() ?? 0xFF6B7280,
      type: TransactionType.fromString(map['type'] as String?),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'iconCode': iconCode,
      'colorValue': colorValue,
      'type': type.name,
    };
  }
}

/// Transaction stored at `users/{uid}/transactions/{id}`.
/// `amountPaise` is always a positive integer in paise (Rs 1 = 100 paise).
class MoneyTransaction {
  const MoneyTransaction({
    required this.id,
    required this.type,
    required this.amountPaise,
    required this.category,
    required this.note,
    required this.date,
    this.createdAt,
  });

  final String id;
  final TransactionType type;
  final int amountPaise;
  final String category;
  final String note;
  final DateTime date;
  final DateTime? createdAt;

  factory MoneyTransaction.fromMap(String id, Map<String, dynamic> map) {
    return MoneyTransaction(
      id: id,
      type: TransactionType.fromString(map['type'] as String?),
      amountPaise: (map['amountPaise'] as num?)?.toInt() ?? 0,
      category: (map['category'] as String?) ?? 'Other',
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
    final safeCategory = category.trim();
    final safeNote = note.trim();
    return {
      'type': type.name,
      'amountPaise': amountPaise,
      'category': safeCategory.length <= 120 ? safeCategory : safeCategory.substring(0, 120),
      'note': safeNote.length <= 500 ? safeNote : safeNote.substring(0, 500),
      'date': Timestamp.fromDate(date),
    };
  }

  MoneyTransaction copyWith({
    String? id,
    TransactionType? type,
    int? amountPaise,
    String? category,
    String? note,
    DateTime? date,
  }) {
    return MoneyTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amountPaise: amountPaise ?? this.amountPaise,
      category: category ?? this.category,
      note: note ?? this.note,
      date: date ?? this.date,
      createdAt: createdAt,
    );
  }
}
