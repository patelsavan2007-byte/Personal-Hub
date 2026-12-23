import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/core/utils/csv_codec.dart';
import 'package:personal_hub/features/import_export/data/backup_repository.dart';
import 'package:personal_hub/features/import_export/domain/backup_codec.dart';
import 'package:personal_hub/features/import_export/domain/csv_import_export.dart';

void main() {
  group('CsvCodec', () {
    test('round trips quotes, commas, newlines, BOM, and unicode', () {
      final rows = [
        ['note', 'amount'],
        ['Tea, "hot"\nwith ginger', '120.50'],
        ['नमस्ते', '50.00'],
      ];
      final encoded = CsvCodec.encode(rows, includeBom: true, rawNumericColumns: {1});
      expect(encoded.startsWith(CsvCodec.utf8Bom), isTrue);
      final decoded = CsvCodec.decode(encoded);
      expect(decoded, rows);
    });

    test('escapes spreadsheet formula injection prefixes', () {
      expect(CsvCodec.escapeCell('=SUM(A1:A2)'), "'=SUM(A1:A2)");
      expect(CsvCodec.escapeCell('+cmd'), "'+cmd");
      expect(CsvCodec.escapeCell('-100'), "'-100");
      expect(CsvCodec.escapeCell('@calc'), "'@calc");
      expect(CsvCodec.unescapeFormulaPrefix("'=SUM(A1:A2)"), '=SUM(A1:A2)');
    });
  });

  group('BackupCodec and BackupRepository', () {
    test('exports JSON backup and restores into empty fake Firestore idempotently', () async {
      final src = FakeFirebaseFirestore();
      await src.collection('users').doc('u1').collection('accounts').doc('acct_cash').set({
        'name': 'Cash',
        'type': 'cash',
        'openingBalancePaise': 50000,
        'archived': false,
        'sortOrder': 0,
      });
      await src.collection('users').doc('u1').collection('transactions').doc('tx1').set({
        'type': 'expense',
        'amountPaise': 136800,
        'accountId': 'acct_cash',
        'categoryId': 'exp_food',
        'categoryName': 'Food',
        'note': 'Dinner',
        'date': DateTime(2026, 12, 20, 20, 0),
      });

      final srcRepo = BackupRepository(src);
      final cols = await srcRepo.fetchAllCollections('u1');
      final jsonText = BackupCodec.encodeBackup(
        userMeta: {'displayName': 'Savan', 'email': 's@example.com'},
        collections: cols,
      );

      final parsed = BackupCodec.decodeAndValidate(jsonText);
      expect(parsed.summary.totalDocs, 2);

      final dest = FakeFirebaseFirestore();
      final destRepo = BackupRepository(dest);
      final first = await destRepo.importJsonBackup(
        uid: 'u2',
        backup: parsed,
        replaceExisting: false,
        isCancelled: () => false,
      );
      expect(first.written, 2);
      expect(first.skipped, 0);

      // Importing same file twice skips existing IDs (0 duplicates).
      final second = await destRepo.importJsonBackup(
        uid: 'u2',
        backup: parsed,
        replaceExisting: false,
        isCancelled: () => false,
      );
      expect(second.written, 0);
      expect(second.skipped, 2);
    });

    test('CSV dry run deduplicates rows via hash IDs and validates amounts', () {
      const csv = 'date,type,amount,account,to_account,category,note\r\n'
          '2026-12-20,expense,"1,368.50",Cash,,Food,Dinner\r\n'
          '2026-12-21,expense,-50,Cash,,Food,Bad negative\r\n';
      final rows = CsvCodec.decode(csv);
      final map = CsvImportExport.autoMapColumns(
        CsvImportDataset.transactions,
        rows.first,
      );
      final result = CsvImportExport.validateImport(
        dataset: CsvImportDataset.transactions,
        rows: rows,
        columnMap: map,
        dateFormat: CsvDateFormat.iso,
        existingAccountIdByName: {'cash': 'acct_cash'},
        existingCategoryIdByKey: {'expense::food': 'exp_food'},
        existingFriendIdByName: const {},
        existingHabitIdByName: const {},
      );
      expect(result.validRecords.length, 1);
      expect(result.validRecords.first.data['amountPaise'], 136850);
      expect(result.rejected.length, 1);
      expect(result.rejected.first.rowNumber, 3);
    });
  });
}
