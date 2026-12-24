import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/utils/id_helpers.dart';
import 'package:personal_hub/features/import_export/domain/backup_codec.dart';
import 'package:personal_hub/features/import_export/domain/csv_import_export.dart';
import 'package:personal_hub/features/migration/domain/schema_v2_defaults.dart';

class ImportProgress {
  const ImportProgress({required this.written, required this.total});
  final int written;
  final int total;
}

class ImportResult {
  const ImportResult({
    required this.written,
    required this.skipped,
    required this.cancelled,
  });

  final int written;
  final int skipped;
  final bool cancelled;
}

/// Reads and writes Firestore user collections for JSON/CSV backup and restore.
class BackupRepository {
  BackupRepository(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _userRef(String uid) =>
      _firestore.collection('users').doc(uid);

  Future<Map<String, List<({String id, Map<String, dynamic> data})>>>
      fetchAllCollections(
    String uid, {
    DateTime? txStart,
    DateTime? txEnd,
  }) async {
    final result =
        <String, List<({String id, Map<String, dynamic> data})>>{};
    for (final name in BackupCodec.collectionNames) {
      final snap = await _userRef(uid).collection(name).get();
      final docs = <({String id, Map<String, dynamic> data})>[];
      for (final d in snap.docs) {
        final data = d.data();
        if (name == 'transactions' && (txStart != null || txEnd != null)) {
          final rawDate = data['date'];
          final dt = rawDate is Timestamp
              ? rawDate.toDate()
              : (rawDate is String ? DateTime.tryParse(rawDate) : null);
          if (dt != null) {
            if (txStart != null && dt.isBefore(txStart)) continue;
            if (txEnd != null && dt.isAfter(txEnd)) continue;
          }
        }
        docs.add((id: d.id, data: data));
      }
      result[name] = docs;
    }
    return result;
  }

  /// Exports selected CSV datasets as one `.csv` (if 1 selected) or a `.zip` bundle.
  Future<({String fileName, Uint8List bytes})> buildCsvExport({
    required String uid,
    required Set<String> selectedCollections,
    required String dateStamp,
    DateTime? txStart,
    DateTime? txEnd,
  }) async {
    final allCols = await fetchAllCollections(
      uid,
      txStart: txStart,
      txEnd: txEnd,
    );

    // Enrich transactions with human-readable account names for CSV export.
    final acctNames = <String, String>{
      for (final a in allCols['accounts'] ?? const [])
        a.id: (a.data['name'] ?? a.id).toString(),
    };
    final enrichedTx = <({String id, Map<String, dynamic> data})>[
      for (final tx in allCols['transactions'] ?? const <({String id, Map<String, dynamic> data})>[])
        (
          id: tx.id,
          data: <String, dynamic>{
            ...tx.data,
            'accountName': acctNames[tx.data['accountId']] ?? tx.data['accountId'],
            if (tx.data['toAccountId'] != null)
              'toAccountName':
                  acctNames[tx.data['toAccountId']] ?? tx.data['toAccountId'],
          },
        ),
    ];
    allCols['transactions'] = enrichedTx;

    final notes = allCols['notes']!;
    allCols['todos'] = notes.where((doc) => doc.data['kind'] == 'todo').toList();
    allCols['notes'] = notes.where((doc) => doc.data['kind'] != 'todo').toList();
    final fileNameMap = {
      'todos': 'todos.csv',
      'transactions': 'transactions.csv',
      'accounts': 'accounts.csv',
      'categories': 'categories.csv',
      'habits': 'habits.csv',
      'habitLogs': 'habit_logs.csv',
      'friends': 'friends.csv',
      'friendEntries': 'friend_entries.csv',
      'notes': 'notes.csv',
      'reminders': 'reminders.csv',
    };

    final ordered = selectedCollections
        .where((c) => fileNameMap.containsKey(c))
        .toList();

    if (ordered.length == 1) {
      final col = ordered.first;
      final csvText =
          CsvImportExport.exportCollection(col, allCols[col] ?? const []);
      return (
        fileName: 'personal-hub-$col-$dateStamp.csv',
        bytes: Uint8List.fromList(utf8.encode(csvText)),
      );
    }

    final archive = Archive();
    for (final col in ordered) {
      final csvText =
          CsvImportExport.exportCollection(col, allCols[col] ?? const []);
      final data = utf8.encode(csvText);
      archive.addFile(ArchiveFile(fileNameMap[col]!, data.length, data));
    }
    final zipBytes = ZipEncoder().encode(archive);
    return (
      fileName: 'personal-hub-csv-$dateStamp.zip',
      bytes: Uint8List.fromList(zipBytes),
    );
  }

  /// Imports a parsed JSON backup in Merge (skip existing) or Replace mode.
  Future<ImportResult> importJsonBackup({
    required String uid,
    required ParsedBackup backup,
    required bool replaceExisting,
    required bool Function() isCancelled,
    void Function(ImportProgress)? onProgress,
  }) async {
    if (replaceExisting) {
      for (final colName in BackupCodec.collectionNames) {
        if (isCancelled()) {
          return const ImportResult(written: 0, skipped: 0, cancelled: true);
        }
        await _deleteCollection(uid, colName);
      }
    }

    final existingByCol = <String, Set<String>>{};
    if (!replaceExisting) {
      for (final colName in BackupCodec.collectionNames) {
        final snap = await _userRef(uid).collection(colName).get();
        existingByCol[colName] = snap.docs.map((d) => d.id).toSet();
      }
    }

    final ops = <({DocumentReference<Map<String, dynamic>> ref, Map<String, dynamic> data})>[];
    var skipped = 0;

    for (final colName in BackupCodec.collectionNames) {
      final docs = backup.collections[colName] ?? const [];
      final existing = existingByCol[colName] ?? const <String>{};
      for (final doc in docs) {
        if (!replaceExisting && existing.contains(doc.id)) {
          skipped++;
          continue;
        }
        ops.add((
          ref: _userRef(uid).collection(colName).doc(doc.id),
          data: BackupCodec.toFirestoreData(doc.data),
        ));
      }
    }

    var written = 0;
    for (var i = 0; i < ops.length; i += AppConstants.firestoreBatchSize) {
      if (isCancelled()) {
        return ImportResult(written: written, skipped: skipped, cancelled: true);
      }
      final end = (i + AppConstants.firestoreBatchSize < ops.length)
          ? i + AppConstants.firestoreBatchSize
          : ops.length;
      final batch = _firestore.batch();
      for (var j = i; j < end; j++) {
        batch.set(ops[j].ref, ops[j].data);
      }
      await batch.commit();
      written = end;
      onProgress?.call(ImportProgress(written: written, total: ops.length));
    }

    if (backup.user['monthlyBudgetPaise'] != null) {
      await _userRef(uid).set(
        {'monthlyBudgetPaise': backup.user['monthlyBudgetPaise']},
        SetOptions(merge: true),
      );
    }

    return ImportResult(written: written, skipped: skipped, cancelled: false);
  }

  /// Writes validated CSV dry-run records (plus any auto-created accounts/categories/friends).
  Future<ImportResult> writeCsvImport({
    required String uid,
    required CsvDryRunResult dryRun,
    required bool createMissingEntities,
    required bool Function() isCancelled,
    void Function(ImportProgress)? onProgress,
  }) async {
    final ops = <({DocumentReference<Map<String, dynamic>> ref, Map<String, dynamic> data})>[];

    if (createMissingEntities) {
      for (final name in dryRun.unknownAccounts) {
        final id = 'acct_${IdHelpers.slug(name)}';
        ops.add((
          ref: _userRef(uid).collection('accounts').doc(id),
          data: {
            'name': name,
            'type': 'other',
            'iconKey': 'account_balance_wallet',
            'colorValue': SchemaV2Defaults.defaultBlue,
            'openingBalancePaise': 0,
            'archived': false,
            'sortOrder': 50,
            'createdAt': FieldValue.serverTimestamp(),
          },
        ));
      }
      for (final key in dryRun.unknownCategories) {
        final parts = key.split('::');
        if (parts.length != 2) continue;
        final type = parts[0] == 'income' ? 'income' : 'expense';
        final name = parts[1];
        final id = '${type == 'income' ? 'inc' : 'exp'}_${IdHelpers.slug(name)}';
        ops.add((
          ref: _userRef(uid).collection('categories').doc(id),
          data: {
            'name': name,
            'type': type,
            'iconKey': 'category',
            'colorValue': SchemaV2Defaults.defaultGrey,
            'archived': false,
            'sortOrder': 50,
          },
        ));
      }
      for (final name in dryRun.unknownFriends) {
        final id = 'fr_${IdHelpers.slug(name)}';
        ops.add((
          ref: _userRef(uid).collection('friends').doc(id),
          data: {
            'name': name,
            'phone': '',
            'lastActivityAt': FieldValue.serverTimestamp(),
            'createdAt': FieldValue.serverTimestamp(),
          },
        ));
      }
    }

    for (final rec in dryRun.validRecords) {
      final data = Map<String, dynamic>.from(rec.data);
      if (data['date'] is DateTime) {
        data['date'] = Timestamp.fromDate(data['date'] as DateTime);
      }
      data['createdAt'] = FieldValue.serverTimestamp();
      if (rec.collection == 'notes') {
        data['updatedAt'] = FieldValue.serverTimestamp();
      }
      ops.add((
        ref: _userRef(uid).collection(rec.collection).doc(rec.id),
        data: data,
      ));
    }

    var written = 0;
    for (var i = 0; i < ops.length; i += AppConstants.firestoreBatchSize) {
      if (isCancelled()) {
        return ImportResult(written: written, skipped: 0, cancelled: true);
      }
      final end = (i + AppConstants.firestoreBatchSize < ops.length)
          ? i + AppConstants.firestoreBatchSize
          : ops.length;
      final batch = _firestore.batch();
      for (var j = i; j < end; j++) {
        batch.set(ops[j].ref, ops[j].data, SetOptions(merge: true));
      }
      await batch.commit();
      written = end;
      onProgress?.call(ImportProgress(written: written, total: ops.length));
    }

    return ImportResult(written: written, skipped: 0, cancelled: false);
  }

  Future<void> _deleteCollection(String uid, String colName) async {
    while (true) {
      final snap = await _userRef(uid)
          .collection(colName)
          .limit(AppConstants.firestoreBatchSize)
          .get();
      if (snap.docs.isEmpty) break;
      final batch = _firestore.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
  }
}
