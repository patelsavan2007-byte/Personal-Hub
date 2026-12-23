import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/utils/icon_registry.dart';
import 'package:personal_hub/features/migration/domain/schema_v2_defaults.dart';

/// Result summary after importing the bundled Loop Habits CSV export.
class LoopImportResult {
  const LoopImportResult({
    required this.habitsImported,
    required this.logsImported,
    this.skippedAlreadyImported = false,
  });

  final int habitsImported;
  final int logsImported;
  final bool skippedAlreadyImported;
}

/// Imports the parsed Loop Habits CSV dataset (`assets/data/loop_habits_import.json`)
/// into the signed-in user's Firestore `habits` and `habitLogs` collections (V2 schema).
///
/// Uses deterministic document IDs so re-running is idempotent (no duplicates).
class LoopHabitsImporter {
  LoopHabitsImporter(this._firestore);

  static const String assetPath = 'assets/data/loop_habits_import.json';
  static const String targetOwnerEmail = 'patelsavan2007@gmail.com';

  final FirebaseFirestore _firestore;

  static int _iconCodeForKey(String key) {
    return IconRegistry.fromKey(key).codePoint;
  }

  static String _logDocId(String habitId, String dateKey) {
    return '${habitId}_${dateKey.replaceAll('-', '')}';
  }

  Future<File> _localFlagFile(String uid) async {
    final dir = await getApplicationDocumentsDirectory();
    return File(
      '${dir.path}${Platform.pathSeparator}loop_import_20261222_$uid.flag',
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

  /// Reads raw JSON from assets (or accepts [rawJson] override for unit tests).
  Future<LoopImportResult> importForUser({
    required String uid,
    bool force = false,
    String? rawJson,
    bool useLocalFlag = true,
  }) async {
    final userRef = _firestore.collection('users').doc(uid);
    final habitsCol = userRef.collection('habits');
    final logsCol = userRef.collection('habitLogs');

    if (!force && useLocalFlag && await hasLocalFlag(uid)) {
      return const LoopImportResult(
        habitsImported: 0,
        logsImported: 0,
        skippedAlreadyImported: true,
      );
    }

    final jsonText = rawJson ?? await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(jsonText) as Map<String, dynamic>;
    final rawHabits = (decoded['habits'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();

    if (!force && rawHabits.isNotEmpty) {
      // Check Firestore so reinstalling on another device never overwrites edits.
      final firstId = rawHabits.first['id'] as String;
      final existingFirst = await habitsCol.doc(firstId).get();
      if (existingFirst.exists) {
        if (useLocalFlag) await _setLocalFlag(uid);
        return const LoopImportResult(
          habitsImported: 0,
          logsImported: 0,
          skippedAlreadyImported: true,
        );
      }
    }

    final writes = <({DocumentReference<Map<String, dynamic>> ref, Map<String, dynamic> data})>[];
    var habitsCount = 0;
    var logsCount = 0;

    for (var idx = 0; idx < rawHabits.length; idx++) {
      final item = rawHabits[idx];
      final habitId = item['id'] as String;
      final position = (item['position'] as num?)?.toInt() ?? (idx + 1);
      final name = (item['name'] as String?)?.trim() ?? 'Habit';
      final iconKey = (item['iconKey'] as String?) ?? 'star';
      final rawColor = (item['colorValue'] as num?)?.toInt();
      final colorValue = SchemaV2Defaults.sanitizeColor(rawColor);
      final days = ((item['days'] as List<dynamic>?) ?? const [1, 2, 3, 4, 5, 6, 7])
          .map((e) => (e as num).toInt())
          .toList();
      final archived = (item['archived'] as bool?) ?? false;

      writes.add((
        ref: habitsCol.doc(habitId),
        data: {
          'name': name.length <= 120 ? name : name.substring(0, 120),
          'type': 'yesno',
          'unit': '',
          'targetValue': 1.0,
          'targetKind': 'atLeast',
          'iconCode': _iconCodeForKey(iconKey),
          'colorValue': colorValue,
          'days': days,
          'archived': archived,
          'sortOrder': position - 1,
          'note': '',
          'createdAt': Timestamp.fromDate(DateTime.utc(2025, 11, 19, 0, 0, position)),
        },
      ));
      habitsCount++;

      final doneDates = (item['doneDates'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toSet();
      for (final dateKey in doneDates) {
        writes.add((
          ref: logsCol.doc(_logDocId(habitId, dateKey)),
          data: {
            'habitId': habitId,
            'dateKey': dateKey,
            'done': true,
            'status': 'done',
          },
        ));
        logsCount++;
      }
    }

    for (var i = 0; i < writes.length; i += AppConstants.firestoreBatchSize) {
      final end = (i + AppConstants.firestoreBatchSize < writes.length)
          ? i + AppConstants.firestoreBatchSize
          : writes.length;
      final batch = _firestore.batch();
      for (var j = i; j < end; j++) {
        batch.set(writes[j].ref, writes[j].data);
      }
      await batch.commit();
    }

    if (useLocalFlag) await _setLocalFlag(uid);

    return LoopImportResult(
      habitsImported: habitsCount,
      logsImported: logsCount,
    );
  }
}
