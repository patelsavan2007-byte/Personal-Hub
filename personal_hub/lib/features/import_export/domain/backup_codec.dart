import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/utils/id_helpers.dart';
import 'package:personal_hub/features/migration/domain/schema_v2_defaults.dart';

class BackupSummary {
  const BackupSummary({
    required this.schemaVersion,
    required this.counts,
    required this.earliestDate,
    required this.latestDate,
  });

  final int schemaVersion;
  final Map<String, int> counts;
  final DateTime? earliestDate;
  final DateTime? latestDate;

  int get totalDocs => counts.values.fold(0, (a, b) => a + b);
}

class ParsedBackup {
  const ParsedBackup({
    required this.schemaVersion,
    required this.user,
    required this.collections,
    required this.summary,
  });

  final int schemaVersion;
  final Map<String, dynamic> user;
  final Map<String, List<({String id, Map<String, dynamic> data})>> collections;
  final BackupSummary summary;
}

/// Encodes and decodes full JSON backups (with v1 -> v2 upgrade mapping).
abstract final class BackupCodec {
  static const List<String> collectionNames = [
    'accounts',
    'categories',
    'transactions',
    'habits',
    'habitLogs',
    'friends',
    'friendEntries',
    'notes',
    'reminders',
  ];

  /// Converts Firestore-specific values (Timestamp) into ISO 8601 UTC strings.
  static dynamic toJsonSafe(dynamic value) {
    if (value is Timestamp) return value.toDate().toUtc().toIso8601String();
    if (value is DateTime) return value.toUtc().toIso8601String();
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): toJsonSafe(entry.value),
      };
    }
    if (value is List) return value.map(toJsonSafe).toList();
    return value;
  }

  /// Restores ISO 8601 timestamp strings for known date fields back into [Timestamp].
  static Map<String, dynamic> toFirestoreData(Map<String, dynamic> raw) {
    const dateKeys = {
      'date',
      'dateTime',
      'createdAt',
      'updatedAt',
      'lastActivityAt',
    };
    final out = <String, dynamic>{};
    for (final entry in raw.entries) {
      final k = entry.key;
      final v = entry.value;
      if (dateKeys.contains(k) && v is String) {
        final parsed = DateTime.tryParse(v);
        out[k] = parsed != null ? Timestamp.fromDate(parsed) : v;
      } else {
        out[k] = v;
      }
    }
    return out;
  }

  static String encodeBackup({
    required Map<String, dynamic> userMeta,
    required Map<String, List<({String id, Map<String, dynamic> data})>>
        collections,
    DateTime? exportedAt,
  }) {
    final ts = (exportedAt ?? DateTime.now()).toUtc().toIso8601String();
    final jsonCollections = <String, List<Map<String, dynamic>>>{};
    for (final name in collectionNames) {
      final docs = collections[name] ?? const [];
      jsonCollections[name] = [
        for (final doc in docs)
          {
            'id': doc.id,
            ...toJsonSafe(doc.data) as Map<String, dynamic>,
          },
      ];
    }

    final root = <String, dynamic>{
      'schemaVersion': AppConstants.currentSchemaVersion,
      'exportedAt': ts,
      'appVersion': AppConstants.appVersion,
      'user': toJsonSafe(userMeta),
      'collections': jsonCollections,
    };
    return const JsonEncoder.withIndent('  ').convert(root);
  }

  /// Validates and parses a JSON backup string, upgrading schema v1 docs to v2.
  static ParsedBackup decodeAndValidate(String jsonText) {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup file must contain a JSON object.');
    }
    final schemaVersion = (decoded['schemaVersion'] as num?)?.toInt();
    if (schemaVersion == null || schemaVersion < 1) {
      throw const FormatException('Missing or invalid schemaVersion.');
    }
    final rawCols = decoded['collections'];
    if (rawCols is! Map<String, dynamic>) {
      throw const FormatException('Missing collections section.');
    }

    final userMap = decoded['user'] is Map<String, dynamic>
        ? Map<String, dynamic>.from(decoded['user'] as Map<String, dynamic>)
        : <String, dynamic>{};

    final collections =
        <String, List<({String id, Map<String, dynamic> data})>>{};
    for (final name in collectionNames) {
      final list = rawCols[name];
      if (list == null) {
        collections[name] = [];
        continue;
      }
      if (list is! List) {
        throw FormatException('Collection "$name" must be a JSON array.');
      }
      final docs = <({String id, Map<String, dynamic> data})>[];
      for (final item in list) {
        if (item is! Map) continue;
        final copy = Map<String, dynamic>.from(item);
        final id = (copy.remove('id') as String?)?.trim() ?? '';
        if (id.isEmpty) continue;
        docs.add((id: id, data: copy));
      }
      collections[name] = docs;
    }

    if (schemaVersion == 1) {
      _upgradeV1ToV2(userMap, collections);
    }

    DateTime? earliest;
    DateTime? latest;
    for (final colName in ['transactions', 'friendEntries', 'notes', 'reminders']) {
      for (final doc in collections[colName] ?? const []) {
        final rawDate = doc.data['date'] ?? doc.data['dateTime'] ?? doc.data['updatedAt'];
        if (rawDate is String) {
          final dt = DateTime.tryParse(rawDate);
          if (dt != null) {
            if (earliest == null || dt.isBefore(earliest)) earliest = dt;
            if (latest == null || dt.isAfter(latest)) latest = dt;
          }
        }
      }
    }

    final counts = {
      for (final name in collectionNames) name: collections[name]?.length ?? 0,
    };

    return ParsedBackup(
      schemaVersion: schemaVersion,
      user: userMap,
      collections: collections,
      summary: BackupSummary(
        schemaVersion: schemaVersion,
        counts: counts,
        earliestDate: earliest,
        latestDate: latest,
      ),
    );
  }

  static void _upgradeV1ToV2(
    Map<String, dynamic> user,
    Map<String, List<({String id, Map<String, dynamic> data})>> cols,
  ) {
    final accounts = cols['accounts']!;
    if (accounts.isEmpty) {
      accounts.add((
        id: SchemaV2Defaults.cashAccountId,
        data: {
          'name': 'Cash',
          'type': 'cash',
          'iconKey': 'payments',
          'colorValue': SchemaV2Defaults.defaultGreen,
          'openingBalancePaise': (user['openingBalancePaise'] as num?)?.toInt() ?? 0,
          'archived': false,
          'sortOrder': 0,
        },
      ));
    }

    final cats = cols['categories']!;
    final catByName = <String, String>{};
    for (final c in cats) {
      final t = (c.data['type'] as String?) ?? 'expense';
      final n = (c.data['name'] as String?) ?? 'Other';
      c.data['colorValue'] =
          SchemaV2Defaults.sanitizeColor((c.data['colorValue'] as num?)?.toInt());
      c.data.putIfAbsent('archived', () => false);
      c.data.putIfAbsent('sortOrder', () => 0);
      catByName[SchemaV2Defaults.normalizeCategoryKey(t, n)] = c.id;
    }

    for (final tx in cols['transactions']!) {
      tx.data.putIfAbsent('accountId', () => SchemaV2Defaults.cashAccountId);
      tx.data.putIfAbsent('toAccountId', () => null);
      final type = (tx.data['type'] as String?) ?? 'expense';
      final name = (tx.data['categoryName'] as String?) ??
          (tx.data['category'] as String?) ??
          'Other';
      tx.data['categoryName'] = name;
      final key = SchemaV2Defaults.normalizeCategoryKey(type, name);
      if ((tx.data['categoryId'] as String?)?.isNotEmpty != true) {
        final existing = catByName[key];
        if (existing != null) {
          tx.data['categoryId'] = existing;
        } else {
          final slug = '${type == 'income' ? 'inc' : 'exp'}_${IdHelpers.slug(name)}';
          catByName[key] = slug;
          tx.data['categoryId'] = slug;
          cats.add((
            id: slug,
            data: {
              'name': name,
              'type': type == 'income' ? 'income' : 'expense',
              'iconKey': 'category',
              'colorValue': SchemaV2Defaults.defaultGrey,
              'archived': false,
              'sortOrder': cats.length,
            },
          ));
        }
      }
    }

    for (final h in cols['habits']!) {
      h.data.putIfAbsent('type', () => 'yesno');
      h.data.putIfAbsent('unit', () => '');
      h.data.putIfAbsent('targetValue', () => 1.0);
      h.data.putIfAbsent('targetKind', () => 'atLeast');
      h.data.putIfAbsent('sortOrder', () => 0);
      h.data.putIfAbsent('note', () => '');
      h.data['colorValue'] =
          SchemaV2Defaults.sanitizeColor((h.data['colorValue'] as num?)?.toInt());
    }

    for (final log in cols['habitLogs']!) {
      final done = (log.data['done'] as bool?) ?? false;
      log.data.putIfAbsent('status', () => done ? 'done' : 'missed');
    }

    for (final n in cols['notes']!) {
      n.data.putIfAbsent('archived', () => false);
      n.data.putIfAbsent('isChecklist', () => false);
      n.data.putIfAbsent('checklist', () => const <Map<String, dynamic>>[]);
    }

    for (final r in cols['reminders']!) {
      r.data.putIfAbsent('vibrate', () => true);
      r.data.putIfAbsent('snoozeMinutes', () => 10);
      r.data.putIfAbsent('soundLabel', () => 'System default');
      r.data.putIfAbsent('weekdays', () => const <int>[]);
    }
  }
}
