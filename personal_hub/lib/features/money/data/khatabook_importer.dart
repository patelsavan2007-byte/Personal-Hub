import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:personal_hub/core/utils/icon_registry.dart';
import 'package:personal_hub/core/utils/id_helpers.dart';
import 'package:personal_hub/features/migration/domain/schema_v2_defaults.dart';

/// Result summary after importing the bundled Khatabook CSV expenses.
class KhatabookImportResult {
  const KhatabookImportResult({
    required this.categoriesImported,
    required this.transactionsImported,
    required this.totalExpensePaise,
    this.skippedAlreadyImported = false,
  });

  final int categoriesImported;
  final int transactionsImported;
  final int totalExpensePaise;
  final bool skippedAlreadyImported;
}

/// Imports deduplicated Khatabook expenses (`assets/data/khatabook_import.json`)
/// into `users/{uid}/categories` and `users/{uid}/transactions` (V2 schema).
class KhatabookImporter {
  KhatabookImporter(this._firestore);

  static const String assetPath = 'assets/data/khatabook_import.json';
  static const String targetOwnerEmail = 'patelsavan2007@gmail.com';

  final FirebaseFirestore _firestore;

  Future<File> _localFlagFile(String uid) async {
    final dir = await getApplicationDocumentsDirectory();
    return File(
      '${dir.path}${Platform.pathSeparator}khatabook_import_20261222_v2_$uid.flag',
    );
  }

  Future<bool> hasLocalFlag(String uid) async {
    try {
      return await (await _localFlagFile(uid)).exists();
    } catch (_) {
      return false;
    }
  }

  Future<void> _setLocalFlag(String uid) async {
    try {
      await (await _localFlagFile(uid)).writeAsString('1', flush: true);
    } catch (_) {
      // Non-fatal in environments without writable documents directory.
    }
  }

  Future<KhatabookImportResult> importForUser({
    required String uid,
    bool force = false,
    String? rawJson,
    bool useLocalFlag = true,
  }) async {
    final userRef = _firestore.collection('users').doc(uid);
    final catsCol = userRef.collection('categories');
    final txsCol = userRef.collection('transactions');

    if (!force && useLocalFlag && await hasLocalFlag(uid)) {
      return const KhatabookImportResult(
        categoriesImported: 0,
        transactionsImported: 0,
        totalExpensePaise: 0,
        skippedAlreadyImported: true,
      );
    }

    final jsonText = rawJson ?? await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(jsonText) as Map<String, dynamic>;
    final rawCats = (decoded['categories'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final rawTxs = (decoded['transactions'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();

    final existingTxSnap = await txsCol.get();
    final existingTxIds = existingTxSnap.docs.map((d) => d.id).toSet();

    final txsToWrite = force
        ? rawTxs
        : rawTxs.where((tx) => !existingTxIds.contains(tx['id'] as String)).toList();

    if (!force && txsToWrite.isEmpty) {
      if (useLocalFlag) await _setLocalFlag(uid);
      return const KhatabookImportResult(
        categoriesImported: 0,
        transactionsImported: 0,
        totalExpensePaise: 0,
        skippedAlreadyImported: true,
      );
    }

    final batch = _firestore.batch();
    var catsCount = 0;
    var txsCount = 0;
    var totalExpensePaise = 0;
    final catIdByName = <String, String>{};

    for (var i = 0; i < rawCats.length; i++) {
      final cat = rawCats[i];
      final id = cat['id'] as String;
      final name = (cat['name'] as String?)?.trim() ?? 'Other';
      final iconKey = (cat['iconKey'] as String?) ?? 'category';
      final colorValue = SchemaV2Defaults.sanitizeColor(
        (cat['colorValue'] as num?)?.toInt(),
      );
      catIdByName[name.toLowerCase()] = id;

      batch.set(
        catsCol.doc(id),
        {
          'name': name.length <= 120 ? name : name.substring(0, 120),
          'type': (cat['type'] as String?) ?? 'expense',
          'iconKey': iconKey,
          'iconCode': IconRegistry.fromKey(iconKey).codePoint,
          'colorValue': colorValue,
          'archived': false,
          'sortOrder': i + 20,
        },
        SetOptions(merge: true),
      );
      catsCount++;
    }

    for (final tx in txsToWrite) {
      final id = tx['id'] as String;
      final type = (tx['type'] as String?) == 'income' ? 'income' : 'expense';
      final amountPaise = (tx['amountPaise'] as num).toInt();
      final category = (tx['category'] as String?)?.trim() ?? 'Other';
      final catId = catIdByName[category.toLowerCase()] ??
          '${type == 'income' ? 'inc' : 'exp'}_${IdHelpers.slug(category)}';
      final note = (tx['note'] as String?)?.trim() ?? '';
      final date = DateTime.parse(tx['dateIso'] as String);

      batch.set(txsCol.doc(id), {
        'type': type,
        'amountPaise': amountPaise,
        'accountId': SchemaV2Defaults.cashAccountId,
        'toAccountId': null,
        'categoryId': catId,
        'categoryName': category.length <= 120 ? category : category.substring(0, 120),
        'note': note.length <= 500 ? note : note.substring(0, 500),
        'date': Timestamp.fromDate(date),
        'createdAt': Timestamp.fromDate(date),
      });
      if (type == 'expense') totalExpensePaise += amountPaise;
      txsCount++;
    }

    await batch.commit();
    if (useLocalFlag) await _setLocalFlag(uid);

    return KhatabookImportResult(
      categoriesImported: catsCount,
      transactionsImported: txsCount,
      totalExpensePaise: totalExpensePaise,
    );
  }
}
