import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/core/utils/icon_registry.dart';

enum AccountType {
  cash,
  bank,
  upi,
  card,
  savings,
  other;

  static AccountType fromString(String? value) {
    return AccountType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AccountType.other,
    );
  }

  String get label => switch (this) {
        AccountType.cash => 'Cash',
        AccountType.bank => 'Bank',
        AccountType.upi => 'UPI',
        AccountType.card => 'Card',
        AccountType.savings => 'Savings',
        AccountType.other => 'Other',
      };
}

/// Account stored at users/{uid}/accounts/{id}.
class MoneyAccount {
  const MoneyAccount({
    required this.id,
    required this.name,
    this.type = AccountType.cash,
    this.iconKey = 'payments',
    this.colorValue = 0xFF4CAF7D,
    this.openingBalancePaise = 0,
    this.archived = false,
    this.sortOrder = 0,
    this.createdAt,
  });

  final String id;
  final String name;
  final AccountType type;
  final String iconKey;
  final int colorValue;
  final int openingBalancePaise;
  final bool archived;
  final int sortOrder;
  final DateTime? createdAt;

  factory MoneyAccount.fromMap(String id, Map<String, dynamic> map) {
    return MoneyAccount(
      id: id,
      name: (map['name'] as String?) ?? 'Account',
      type: AccountType.fromString(map['type'] as String?),
      iconKey: (map['iconKey'] as String?) ?? 'account_balance_wallet',
      colorValue: (map['colorValue'] as num?)?.toInt() ?? 0xFF5AA9F6,
      openingBalancePaise: (map['openingBalancePaise'] as num?)?.toInt() ?? 0,
      archived: (map['archived'] as bool?) ?? false,
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
      createdAt: _toDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    final safe = name.trim();
    return {
      'name': safe.length <= 120 ? safe : safe.substring(0, 120),
      'type': type.name,
      'iconKey': iconKey,
      'colorValue': colorValue,
      'openingBalancePaise': openingBalancePaise,
      'archived': archived,
      'sortOrder': sortOrder,
    };
  }

  MoneyAccount copyWith({
    String? id,
    String? name,
    AccountType? type,
    String? iconKey,
    int? colorValue,
    int? openingBalancePaise,
    bool? archived,
    int? sortOrder,
  }) {
    return MoneyAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      openingBalancePaise: openingBalancePaise ?? this.openingBalancePaise,
      archived: archived ?? this.archived,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt,
    );
  }
}

enum TransactionType {
  expense,
  income,
  transfer;

  static TransactionType fromString(String? value) {
    return switch (value) {
      'income' => TransactionType.income,
      'transfer' => TransactionType.transfer,
      _ => TransactionType.expense,
    };
  }

  String get label => switch (this) {
        TransactionType.expense => 'Expense',
        TransactionType.income => 'Income',
        TransactionType.transfer => 'Transfer',
      };
}

/// Category stored at users/{uid}/categories/{id}.
class MoneyCategory {
  const MoneyCategory({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    required this.type,
    this.archived = false,
    this.sortOrder = 0,
    this.budgetPaise,
  });

  final String id;
  final String name;
  final String iconKey;
  final int colorValue;
  final TransactionType type;
  final bool archived;
  final int sortOrder;
  final int? budgetPaise;

  int get iconCode => IconRegistry.fromKey(iconKey).codePoint;

  factory MoneyCategory.fromMap(String id, Map<String, dynamic> map) {
    final rawKey = map['iconKey'] as String?;
    final rawCode = (map['iconCode'] as num?)?.toInt();
    final key = (rawKey != null && rawKey.isNotEmpty)
        ? rawKey
        : (rawCode != null ? IconRegistry.keyFromCodePoint(rawCode) : 'category');

    return MoneyCategory(
      id: id,
      name: (map['name'] as String?) ?? 'Other',
      iconKey: key,
      colorValue: (map['colorValue'] as num?)?.toInt() ?? 0xFF8E959E,
      type: (map['type'] as String?) == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      archived: (map['archived'] as bool?) ?? false,
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
      budgetPaise: (map['budgetPaise'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    final safe = name.trim();
    return {
      'name': safe.length <= 120 ? safe : safe.substring(0, 120),
      'iconKey': iconKey,
      'iconCode': iconCode,
      'colorValue': colorValue,
      'type': type == TransactionType.income ? 'income' : 'expense',
      'archived': archived,
      'sortOrder': sortOrder,
      'budgetPaise': budgetPaise,
    };
  }

  MoneyCategory copyWith({
    String? id,
    String? name,
    String? iconKey,
    int? colorValue,
    TransactionType? type,
    bool? archived,
    int? sortOrder,
    int? budgetPaise,
    bool clearBudget = false,
  }) {
    return MoneyCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      type: type ?? this.type,
      archived: archived ?? this.archived,
      sortOrder: sortOrder ?? this.sortOrder,
      budgetPaise: clearBudget ? null : (budgetPaise ?? this.budgetPaise),
    );
  }
}

/// Transaction stored at users/{uid}/transactions/{id}.
/// amountPaise is always a positive integer in paise.
class MoneyTransaction {
  const MoneyTransaction({
    required this.id,
    required this.type,
    required this.amountPaise,
    required this.accountId,
    this.toAccountId,
    this.categoryId = '',
    required this.categoryName,
    required this.note,
    required this.date,
    this.createdAt,
  });

  final String id;
  final TransactionType type;
  final int amountPaise;
  final String accountId;
  final String? toAccountId;
  final String categoryId;
  final String categoryName;
  final String note;
  final DateTime date;
  final DateTime? createdAt;

  String get category => categoryName;

  factory MoneyTransaction.fromMap(String id, Map<String, dynamic> map) {
    final legacyCategory = (map['category'] as String?) ?? '';
    final catName = (map['categoryName'] as String?) ??
        (legacyCategory.isNotEmpty ? legacyCategory : 'Other');

    return MoneyTransaction(
      id: id,
      type: TransactionType.fromString(map['type'] as String?),
      amountPaise: (map['amountPaise'] as num?)?.toInt() ?? 0,
      accountId: (map['accountId'] as String?) ?? 'acct_cash',
      toAccountId: map['toAccountId'] as String?,
      categoryId: (map['categoryId'] as String?) ?? '',
      categoryName: catName,
      note: (map['note'] as String?) ?? '',
      date: _toDate(map['date']) ?? DateTime.now(),
      createdAt: _toDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    final safeCat = categoryName.trim();
    final safeNote = note.trim();
    return {
      'type': type.name,
      'amountPaise': amountPaise,
      'accountId': accountId,
      'toAccountId': type == TransactionType.transfer ? toAccountId : null,
      'categoryId': type == TransactionType.transfer ? '' : categoryId,
      'categoryName': safeCat.length <= 120 ? safeCat : safeCat.substring(0, 120),
      'note': safeNote.length <= 500 ? safeNote : safeNote.substring(0, 500),
      'date': Timestamp.fromDate(date),
    };
  }

  MoneyTransaction copyWith({
    String? id,
    TransactionType? type,
    int? amountPaise,
    String? accountId,
    String? toAccountId,
    String? categoryId,
    String? categoryName,
    String? note,
    DateTime? date,
  }) {
    return MoneyTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amountPaise: amountPaise ?? this.amountPaise,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      note: note ?? this.note,
      date: date ?? this.date,
      createdAt: createdAt,
    );
  }
}

DateTime? _toDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
