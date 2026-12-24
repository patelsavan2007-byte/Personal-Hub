import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/utils/csv_codec.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/utils/id_helpers.dart';
import 'package:personal_hub/features/friends/data/models/friend_models.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/features/migration/domain/schema_v2_defaults.dart';

enum CsvImportDataset {
  transactions,
  friendEntries,
  habitLogs,
  notes;

  String get label => switch (this) {
        CsvImportDataset.transactions => 'Transactions',
        CsvImportDataset.friendEntries => 'Friend entries',
        CsvImportDataset.habitLogs => 'Habit logs',
        CsvImportDataset.notes => 'Notes',
      };

  List<String> get targetFields => switch (this) {
        CsvImportDataset.transactions => const [
            'date',
            'type',
            'amount',
            'account',
            'to_account',
            'category',
            'note',
          ],
        CsvImportDataset.friendEntries => const [
            'date',
            'friend',
            'type',
            'amount',
            'note',
          ],
        CsvImportDataset.habitLogs => const [
            'habit',
            'date',
            'status',
            'value',
          ],
        CsvImportDataset.notes => const [
            'title',
            'body',
            'pinned',
            'archived',
          ],
      };

  String get templateCsv => switch (this) {
        CsvImportDataset.transactions =>
          CsvCodec.encode([
            ['date', 'type', 'amount', 'account', 'to_account', 'category', 'note'],
            ['2026-12-20T12:30:00+05:30', 'expense', '150.00', 'Cash', '', 'Food', 'Lunch'],
          ], rawNumericColumns: {2}),
        CsvImportDataset.friendEntries =>
          CsvCodec.encode([
            ['date', 'friend', 'type', 'amount', 'note'],
            ['2026-12-20T18:00:00+05:30', 'Rohan', 'To collect', '250.00', 'Movie ticket'],
          ], rawNumericColumns: {3}),
        CsvImportDataset.habitLogs =>
          CsvCodec.encode([
            ['habit', 'date', 'status', 'value'],
            ['Running', '2026-12-20', 'done', '5'],
          ], rawNumericColumns: {3}),
        CsvImportDataset.notes =>
          CsvCodec.encode([
            ['title', 'body', 'pinned', 'archived'],
            ['Grocery list', 'Milk and bread', 'false', 'false'],
          ]),
      };

  String get templateReadme => switch (this) {
        CsvImportDataset.transactions =>
          'Example row above is a format guide. Replace it with your rows. Valid types: expense, income, transfer.',
        CsvImportDataset.friendEntries =>
          'Example row above is a format guide. Use To collect, To pay, They paid me or I paid them.',
        CsvImportDataset.habitLogs =>
          'Example row above is a format guide. Valid status: done, missed, skipped. Date format: YYYY-MM-DD.',
        CsvImportDataset.notes =>
          'Example row above is a format guide. pinned and archived accept true or false.',
      };
}

enum CsvDateFormat {
  iso,
  dmy,
  mdy;

  String get label => switch (this) {
        CsvDateFormat.iso => 'ISO (YYYY-MM-DD)',
        CsvDateFormat.dmy => 'DD/MM/YYYY',
        CsvDateFormat.mdy => 'MM/DD/YYYY',
      };
}

class CsvRejectedRow {
  const CsvRejectedRow({required this.rowNumber, required this.reason});
  final int rowNumber;
  final String reason;
}

class CsvDryRunResult {
  const CsvDryRunResult({
    required this.validRecords,
    required this.rejected,
    required this.unknownAccounts,
    required this.unknownCategories,
    required this.unknownFriends,
    required this.tooManyRows,
  });

  final List<({String id, String collection, Map<String, dynamic> data})>
      validRecords;
  final List<CsvRejectedRow> rejected;
  final Set<String> unknownAccounts;
  final Set<String> unknownCategories;
  final Set<String> unknownFriends;
  final bool tooManyRows;
}

/// Pure CSV exporters, auto-mapper, strict date parser, and dry-run validator.
abstract final class CsvImportExport {
  /// Builds CSV bytes string for any supported collection name.
  static String exportCollection(
    String collection,
    List<({String id, Map<String, dynamic> data})> docs,
  ) {
    String fmtDate(dynamic raw) {
      if (raw is DateTime) return DateHelpers.formatIsoWithOffset(raw);
      if (raw is String) {
        final dt = DateTime.tryParse(raw);
        if (dt != null) return DateHelpers.formatIsoWithOffset(dt);
        return raw;
      }
      return '';
    }

    String fmtPaise(dynamic raw) {
      final p = (raw as num?)?.toInt() ?? 0;
      return MoneyHelpers.formatRupeesPlain(p);
    }

    switch (collection) {
      case 'transactions':
        return CsvCodec.encode([
          ['id', 'date', 'type', 'amount', 'account', 'to_account', 'category', 'note'],
          for (final d in docs)
            [
              d.id,
              fmtDate(d.data['date']),
              (d.data['type'] ?? '').toString(),
              fmtPaise(d.data['amountPaise']),
              (d.data['accountName'] ?? d.data['accountId'] ?? '').toString(),
              (d.data['toAccountName'] ?? d.data['toAccountId'] ?? '').toString(),
              (d.data['categoryName'] ?? d.data['category'] ?? '').toString(),
              (d.data['note'] ?? '').toString(),
            ],
        ], rawNumericColumns: {3});
      case 'accounts':
        return CsvCodec.encode([
          ['id', 'name', 'type', 'opening_balance', 'archived', 'sort_order'],
          for (final d in docs)
            [
              d.id,
              (d.data['name'] ?? '').toString(),
              (d.data['type'] ?? '').toString(),
              fmtPaise(d.data['openingBalancePaise']),
              (d.data['archived'] ?? false).toString(),
              (d.data['sortOrder'] ?? 0).toString(),
            ],
        ], rawNumericColumns: {3, 5});
      case 'categories':
        return CsvCodec.encode([
          ['id', 'name', 'type', 'budget', 'archived', 'sort_order'],
          for (final d in docs)
            [
              d.id,
              (d.data['name'] ?? '').toString(),
              (d.data['type'] ?? '').toString(),
              d.data['budgetPaise'] != null ? fmtPaise(d.data['budgetPaise']) : '',
              (d.data['archived'] ?? false).toString(),
              (d.data['sortOrder'] ?? 0).toString(),
            ],
        ], rawNumericColumns: {3, 5});
      case 'habits':
        return CsvCodec.encode([
          ['id', 'name', 'type', 'unit', 'target_value', 'target_kind', 'days', 'archived', 'note'],
          for (final d in docs)
            [
              d.id,
              (d.data['name'] ?? '').toString(),
              (d.data['type'] ?? 'yesno').toString(),
              (d.data['unit'] ?? '').toString(),
              (d.data['targetValue'] ?? 1).toString(),
              (d.data['targetKind'] ?? 'atLeast').toString(),
              (d.data['days'] is List) ? (d.data['days'] as List).join('|') : '',
              (d.data['archived'] ?? false).toString(),
              (d.data['note'] ?? '').toString(),
            ],
        ], rawNumericColumns: {4});
      case 'habitLogs':
        return CsvCodec.encode([
          ['id', 'habit_id', 'date_key', 'status', 'value'],
          for (final d in docs)
            [
              d.id,
              (d.data['habitId'] ?? '').toString(),
              (d.data['dateKey'] ?? '').toString(),
              (d.data['status'] ?? ((d.data['done'] == true) ? 'done' : 'missed')).toString(),
              d.data['value']?.toString() ?? '',
            ],
        ], rawNumericColumns: {4});
      case 'friends':
        return CsvCodec.encode([
          ['id', 'name', 'phone', 'last_activity_at'],
          for (final d in docs)
            [
              d.id,
              (d.data['name'] ?? '').toString(),
              (d.data['phone'] ?? '').toString(),
              fmtDate(d.data['lastActivityAt']),
            ],
        ]);
      case 'friendEntries':
        return CsvCodec.encode([
          ['id', 'date', 'friend_id', 'type', 'amount', 'note'],
          for (final d in docs)
            [
              d.id,
              fmtDate(d.data['date']),
              (d.data['friendId'] ?? '').toString(),
              FriendEntryType.fromString(d.data['type'] as String?).label,
              fmtPaise(d.data['amountPaise']),
              (d.data['note'] ?? '').toString(),
            ],
        ], rawNumericColumns: {4});
      case 'todos':
        return CsvCodec.encode([
          ['id','task','details','due_day','starred','done'],
          for(final d in docs) [
            d.id, (d.data['title']??'').toString(), (d.data['body']??'').toString(),
            (d.data['dueDay']??'').toString(), (d.data['pinned']==true).toString(),
            (d.data['done']==true).toString(),
          ],
        ]);
      case 'notes':
        return CsvCodec.encode([
          ['id', 'title', 'body', 'pinned', 'archived', 'is_checklist', 'updated_at'],
          for (final d in docs)
            [
              d.id,
              (d.data['title'] ?? '').toString(),
              (d.data['body'] ?? '').toString(),
              (d.data['pinned'] ?? false).toString(),
              (d.data['archived'] ?? false).toString(),
              (d.data['isChecklist'] ?? false).toString(),
              fmtDate(d.data['updatedAt']),
            ],
        ]);
      case 'reminders':
        return CsvCodec.encode([
          ['id', 'title', 'note', 'date_time', 'repeat', 'kind', 'sound_label', 'enabled'],
          for (final d in docs)
            [
              d.id,
              (d.data['title'] ?? '').toString(),
              (d.data['note'] ?? '').toString(),
              fmtDate(d.data['dateTime']),
              (d.data['repeat'] ?? 'none').toString(),
              (d.data['kind'] ?? 'notification').toString(),
              (d.data['soundLabel'] ?? 'System default').toString(),
              (d.data['enabled'] ?? true).toString(),
            ],
        ]);
      default:
        return '';
    }
  }

  /// Auto-matches target fields to header column indices (case-insensitive).
  static Map<String, int?> autoMapColumns(
    CsvImportDataset dataset,
    List<String> headers,
  ) {
    final lowerHeaders = [
      for (final h in headers)
        h.trim().toLowerCase().replaceAll(' ', '_').replaceAll('-', '_'),
    ];
    final map = <String, int?>{};
    for (final field in dataset.targetFields) {
      var found = lowerHeaders.indexOf(field);
      if (found == -1) {
        if (field == 'amount') {
          found = lowerHeaders.indexWhere((h) => h.contains('amt') || h.contains('amount') || h.contains('rupee'));
        } else if (field == 'note') {
          found = lowerHeaders.indexWhere((h) => h.contains('note') || h.contains('desc') || h.contains('remark'));
        } else if (field == 'account') {
          found = lowerHeaders.indexWhere((h) => h == 'wallet' || h == 'account_name' || h.contains('account'));
        } else if (field == 'to_account') {
          found = lowerHeaders.indexWhere((h) => h.contains('to_acct') || h.contains('to_account'));
        } else if (field == 'category') {
          found = lowerHeaders.indexWhere((h) => h.contains('cat'));
        } else if (field == 'friend') {
          found = lowerHeaders.indexWhere((h) => h.contains('friend') || h.contains('party') || h.contains('name'));
        } else if (field == 'habit') {
          found = lowerHeaders.indexWhere((h) => h.contains('habit') || h.contains('name'));
        } else if (field == 'date') {
          found = lowerHeaders.indexWhere((h) => h.contains('date') || h.contains('time'));
        }
      }
      map[field] = found >= 0 ? found : null;
    }
    return map;
  }

  static DateTime? parseDate(String raw, CsvDateFormat format) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    if (format == CsvDateFormat.iso) {
      return DateTime.tryParse(s);
    }
    final m = RegExp(r'^(\d{1,2})[/\-](\d{1,2})[/\-](\d{4})(?:[ T](\d{1,2}):(\d{2}))?$').firstMatch(s);
    if (m == null) return DateTime.tryParse(s);
    final a = int.parse(m.group(1)!);
    final b = int.parse(m.group(2)!);
    final year = int.parse(m.group(3)!);
    final hour = m.group(4) != null ? int.parse(m.group(4)!) : 12;
    final min = m.group(5) != null ? int.parse(m.group(5)!) : 0;
    final day = format == CsvDateFormat.dmy ? a : b;
    final month = format == CsvDateFormat.dmy ? b : a;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    return DateTime(year, month, day, hour, min);
  }

  static CsvDryRunResult validateImport({
    required CsvImportDataset dataset,
    required List<List<String>> rows,
    required Map<String, int?> columnMap,
    required CsvDateFormat dateFormat,
    required Map<String, String> existingAccountIdByName,
    required Map<String, String> existingCategoryIdByKey,
    required Map<String, String> existingFriendIdByName,
    required Map<String, String> existingHabitIdByName,
  }) {
    if (rows.length <= 1) {
      return const CsvDryRunResult(
        validRecords: [],
        rejected: [],
        unknownAccounts: {},
        unknownCategories: {},
        unknownFriends: {},
        tooManyRows: false,
      );
    }
    final dataRows = rows.sublist(1);
    if (dataRows.length > AppConstants.maxCsvImportRows) {
      return const CsvDryRunResult(
        validRecords: [],
        rejected: [],
        unknownAccounts: {},
        unknownCategories: {},
        unknownFriends: {},
        tooManyRows: true,
      );
    }

    String cell(List<String> row, String field) {
      final idx = columnMap[field];
      if (idx == null || idx < 0 || idx >= row.length) return '';
      return CsvCodec.unescapeFormulaPrefix(row[idx].trim());
    }

    final valid = <({String id, String collection, Map<String, dynamic> data})>[];
    final rejected = <CsvRejectedRow>[];
    final unknownAccts = <String>{};
    final unknownCats = <String>{};
    final unknownFriends = <String>{};

    for (var i = 0; i < dataRows.length; i++) {
      final rowNum = i + 2; // 1-indexed including header
      final row = dataRows[i];
      if (row.every((c) => c.trim().isEmpty)) continue;

      final hashId = 'csv_${IdHelpers.deterministicHex('${dataset.name}|${row.join('|')}')}';

      switch (dataset) {
        case CsvImportDataset.transactions:
          final dt = parseDate(cell(row, 'date'), dateFormat);
          if (dt == null) {
            rejected.add(CsvRejectedRow(rowNumber: rowNum, reason: 'Invalid date'));
            continue;
          }
          final type = cell(row, 'type').toLowerCase();
          if (!{'expense', 'income', 'transfer'}.contains(type)) {
            rejected.add(CsvRejectedRow(rowNumber: rowNum, reason: 'Invalid type "$type"'));
            continue;
          }
          final amountPaise = MoneyHelpers.parseRupeesToPaise(cell(row, 'amount'));
          if (amountPaise == null || amountPaise <= 0) {
            rejected.add(CsvRejectedRow(rowNumber: rowNum, reason: 'Invalid amount'));
            continue;
          }
          final acctName = cell(row, 'account').isEmpty ? 'Cash' : cell(row, 'account');
          final acctId = existingAccountIdByName[acctName.toLowerCase()] ??
              'acct_${IdHelpers.slug(acctName)}';
          if (!existingAccountIdByName.containsKey(acctName.toLowerCase())) {
            unknownAccts.add(acctName);
          }

          String? toAcctId;
          var catId = '';
          var catName = 'Transfer';
          if (type == 'transfer') {
            final toName = cell(row, 'to_account');
            if (toName.isEmpty) {
              rejected.add(CsvRejectedRow(rowNumber: rowNum, reason: 'Transfer missing to_account'));
              continue;
            }
            toAcctId = existingAccountIdByName[toName.toLowerCase()] ??
                'acct_${IdHelpers.slug(toName)}';
            if (!existingAccountIdByName.containsKey(toName.toLowerCase())) {
              unknownAccts.add(toName);
            }
          } else {
            catName = cell(row, 'category').isEmpty ? 'Other' : cell(row, 'category');
            final catKey = SchemaV2Defaults.normalizeCategoryKey(type, catName);
            catId = existingCategoryIdByKey[catKey] ??
                '${type == 'income' ? 'inc' : 'exp'}_${IdHelpers.slug(catName)}';
            if (!existingCategoryIdByKey.containsKey(catKey)) {
              unknownCats.add('$type::$catName');
            }
          }

          final note = cell(row, 'note');
          valid.add((
            id: hashId,
            collection: 'transactions',
            data: {
              'type': type,
              'amountPaise': amountPaise,
              'accountId': acctId,
              'toAccountId': toAcctId,
              'categoryId': catId,
              'categoryName': catName.length <= 120 ? catName : catName.substring(0, 120),
              'note': note.length <= 500 ? note : note.substring(0, 500),
              'date': dt,
            },
          ));

        case CsvImportDataset.friendEntries:
          final dt = parseDate(cell(row, 'date'), dateFormat);
          if (dt == null) {
            rejected.add(CsvRejectedRow(rowNumber: rowNum, reason: 'Invalid date'));
            continue;
          }
          final friendName = cell(row, 'friend');
          if (friendName.isEmpty) {
            rejected.add(CsvRejectedRow(rowNumber: rowNum, reason: 'Missing friend name'));
            continue;
          }
          final type = switch (cell(row, 'type').toLowerCase()) {
            'to collect' => 'gave',
            'to pay' => 'took',
            'they paid me' => 'received',
            'i paid them' => 'paid',
            final value => value,
          };
          if (!{'gave', 'took', 'received', 'paid'}.contains(type)) {
            rejected.add(CsvRejectedRow(rowNumber: rowNum, reason: 'Invalid type "$type"'));
            continue;
          }
          final amountPaise = MoneyHelpers.parseRupeesToPaise(cell(row, 'amount'));
          if (amountPaise == null || amountPaise <= 0) {
            rejected.add(CsvRejectedRow(rowNumber: rowNum, reason: 'Invalid amount'));
            continue;
          }
          final friendId = existingFriendIdByName[friendName.toLowerCase()] ??
              'fr_${IdHelpers.slug(friendName)}';
          if (!existingFriendIdByName.containsKey(friendName.toLowerCase())) {
            unknownFriends.add(friendName);
          }
          final note = cell(row, 'note');
          valid.add((
            id: hashId,
            collection: 'friendEntries',
            data: {
              'friendId': friendId,
              'type': type,
              'amountPaise': amountPaise,
              'note': note.length <= 500 ? note : note.substring(0, 500),
              'date': dt,
            },
          ));

        case CsvImportDataset.habitLogs:
          final habitName = cell(row, 'habit');
          final habitId = existingHabitIdByName[habitName.toLowerCase()];
          if (habitId == null) {
            rejected.add(CsvRejectedRow(rowNumber: rowNum, reason: 'Unknown habit "$habitName"'));
            continue;
          }
          final dt = parseDate(cell(row, 'date'), dateFormat);
          if (dt == null) {
            rejected.add(CsvRejectedRow(rowNumber: rowNum, reason: 'Invalid date'));
            continue;
          }
          final status = cell(row, 'status').toLowerCase();
          if (!{'done', 'missed', 'skipped'}.contains(status)) {
            rejected.add(CsvRejectedRow(rowNumber: rowNum, reason: 'Invalid status "$status"'));
            continue;
          }
          final rawVal = cell(row, 'value');
          final val = rawVal.isEmpty ? null : double.tryParse(rawVal);
          final dateKey = DateHelpers.toIsoDay(dt);
          final logId = '${habitId}_${DateHelpers.toCompactDay(dt)}';
          valid.add((
            id: logId,
            collection: 'habitLogs',
            data: {
              'habitId': habitId,
              'dateKey': dateKey,
              'done': status == 'done',
              'status': status,
              'value': ?val,
            },
          ));

        case CsvImportDataset.notes:
          final title = cell(row, 'title');
          final body = cell(row, 'body');
          if (title.isEmpty && body.isEmpty) {
            rejected.add(CsvRejectedRow(rowNumber: rowNum, reason: 'Empty note'));
            continue;
          }
          final pinned = cell(row, 'pinned').toLowerCase() == 'true';
          final archived = cell(row, 'archived').toLowerCase() == 'true';
          valid.add((
            id: hashId,
            collection: 'notes',
            data: {
              'title': title.length <= 120 ? title : title.substring(0, 120),
              'body': body.length <= 20000 ? body : body.substring(0, 20000),
              'colorValue': 0,
              'pinned': pinned,
              'archived': archived,
              'isChecklist': false,
              'checklist': const <Map<String, dynamic>>[],
            },
          ));
      }
    }

    return CsvDryRunResult(
      validRecords: valid,
      rejected: rejected,
      unknownAccounts: unknownAccts,
      unknownCategories: unknownCats,
      unknownFriends: unknownFriends,
      tooManyRows: false,
    );
  }
}
