import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/utils/id_helpers.dart';
import 'package:personal_hub/features/migration/domain/schema_v2_defaults.dart';

/// Idempotent schema v1 -> v2 migrator safe for offline and multi-device use.
///
/// Steps:
/// 1. Ensure default Cash account exists carrying old openingBalancePaise.
/// 2. Backfill accountId, categoryId, and categoryName on old transactions
///    (creating deterministic categories for any unknown legacy names).
/// 3. Backfill type="yesno", sortOrder, and non-purple color on old habits.
/// 4. Backfill lastActivityAt on friends from their newest entry.
/// 5. Backfill kind, vibrate, snoozeMinutes, soundLabel, weekdays on reminders.
/// 6. Backfill archived=false and checklist fields on notes.
/// 7. Write schemaVersion=2 last.
class SchemaV2Migrator {
  SchemaV2Migrator(this._firestore);

  final FirebaseFirestore _firestore;

  Future<bool> migrateToV2(String uid) async {
    final userRef = _firestore.collection('users').doc(uid);
    final userSnap = await userRef.get();
    if (!userSnap.exists) return false;

    final userData = userSnap.data() ?? const <String, dynamic>{};
    final currentVersion = (userData['schemaVersion'] as num?)?.toInt() ?? 1;
    if (currentVersion >= AppConstants.currentSchemaVersion) {
      return false;
    }

    final ops = <({DocumentReference<Map<String, dynamic>> ref, Map<String, dynamic> data, bool merge})>[];
    final openingPaise = (userData['openingBalancePaise'] as num?)?.toInt() ?? 0;

    // 1. Accounts: ensure acct_cash exists with old openingBalancePaise.
    final accountsCol = userRef.collection('accounts');
    final accountsSnap = await accountsCol.get();
    final existingAccountIds = accountsSnap.docs.map((d) => d.id).toSet();

    if (!existingAccountIds.contains(SchemaV2Defaults.cashAccountId)) {
      ops.add((
        ref: accountsCol.doc(SchemaV2Defaults.cashAccountId),
        data: {
          'name': 'Cash',
          'type': 'cash',
          'iconKey': 'payments',
          'colorValue': SchemaV2Defaults.defaultGreen,
          'openingBalancePaise': openingPaise,
          'archived': false,
          'sortOrder': 0,
          'createdAt': FieldValue.serverTimestamp(),
        },
        merge: true,
      ));
      existingAccountIds.add(SchemaV2Defaults.cashAccountId);
    }

    // 2. Categories: index existing categories by lowercase type::name.
    final catsCol = userRef.collection('categories');
    final catsSnap = await catsCol.get();
    final catIdByKey = <String, String>{};
    final createdCatIds = <String>{};

    for (var i = 0; i < catsSnap.docs.length; i++) {
      final doc = catsSnap.docs[i];
      final d = doc.data();
      final name = (d['name'] as String?) ?? 'Other';
      final type = (d['type'] as String?) == 'income' ? 'income' : 'expense';
      catIdByKey[SchemaV2Defaults.normalizeCategoryKey(type, name)] = doc.id;

      final patch = <String, dynamic>{};
      if (d['archived'] == null) patch['archived'] = false;
      if (d['sortOrder'] == null) patch['sortOrder'] = i;
      final cleanColor = SchemaV2Defaults.sanitizeColor(
        (d['colorValue'] as num?)?.toInt(),
        fallback: SchemaV2Defaults.defaultGrey,
      );
      if (d['colorValue'] != cleanColor) patch['colorValue'] = cleanColor;
      if (patch.isNotEmpty) {
        ops.add((ref: doc.reference, data: patch, merge: true));
      }
    }

    // 2b. Transactions: backfill accountId, categoryId, categoryName.
    final txSnap = await userRef.collection('transactions').get();
    for (final doc in txSnap.docs) {
      final d = doc.data();
      final type = (d['type'] as String?) ?? 'expense';
      final patch = <String, dynamic>{};

      if (d['accountId'] == null || (d['accountId'] as String).isEmpty) {
        patch['accountId'] = SchemaV2Defaults.cashAccountId;
      }

      if (type != 'transfer') {
        final rawName = (d['categoryName'] as String?) ??
            (d['category'] as String?) ??
            'Other';
        final catName = rawName.trim().isEmpty ? 'Other' : rawName.trim();
        final normType = type == 'income' ? 'income' : 'expense';
        final key = SchemaV2Defaults.normalizeCategoryKey(normType, catName);
        var catId = catIdByKey[key];
        if (catId == null) {
          catId = '${normType == 'income' ? 'inc' : 'exp'}_${IdHelpers.slug(catName)}';
          catIdByKey[key] = catId;
          if (!createdCatIds.contains(catId)) {
            createdCatIds.add(catId);
            ops.add((
              ref: catsCol.doc(catId),
              data: {
                'name': catName.length <= 120 ? catName : catName.substring(0, 120),
                'type': normType,
                'iconKey': 'category',
                'colorValue': SchemaV2Defaults.defaultGrey,
                'archived': false,
                'sortOrder': catIdByKey.length,
              },
              merge: true,
            ));
          }
        }
        if (d['categoryId'] != catId) patch['categoryId'] = catId;
        if (d['categoryName'] != catName) patch['categoryName'] = catName;
      }

      if (patch.isNotEmpty) {
        ops.add((ref: doc.reference, data: patch, merge: true));
      }
    }

    // 3. Habits: backfill type=yesno, sortOrder, non-purple color.
    final habitsSnap = await userRef.collection('habits').get();
    for (var i = 0; i < habitsSnap.docs.length; i++) {
      final doc = habitsSnap.docs[i];
      final d = doc.data();
      final patch = <String, dynamic>{};
      if (d['type'] == null) patch['type'] = 'yesno';
      if (d['targetValue'] == null) patch['targetValue'] = 1.0;
      if (d['targetKind'] == null) patch['targetKind'] = 'atLeast';
      if (d['unit'] == null) patch['unit'] = '';
      if (d['note'] == null) patch['note'] = '';
      if (d['sortOrder'] == null) patch['sortOrder'] = i;
      final cleanColor = SchemaV2Defaults.sanitizeColor(
        (d['colorValue'] as num?)?.toInt(),
      );
      if (d['colorValue'] != cleanColor) patch['colorValue'] = cleanColor;
      if (patch.isNotEmpty) {
        ops.add((ref: doc.reference, data: patch, merge: true));
      }
    }

    // 3b. HabitLogs: backfill status from legacy done boolean.
    final logsSnap = await userRef.collection('habitLogs').get();
    for (final doc in logsSnap.docs) {
      final d = doc.data();
      if (d['status'] == null) {
        final done = (d['done'] as bool?) ?? false;
        ops.add((
          ref: doc.reference,
          data: {'status': done ? 'done' : 'missed'},
          merge: true,
        ));
      }
    }

    // 4. Friends: backfill lastActivityAt from newest friendEntry.
    final entriesSnap = await userRef.collection('friendEntries').get();
    final newestByFriend = <String, DateTime>{};
    for (final doc in entriesSnap.docs) {
      final d = doc.data();
      final friendId = (d['friendId'] as String?) ?? '';
      final rawDate = d['date'];
      final dt = rawDate is Timestamp ? rawDate.toDate() : null;
      if (friendId.isEmpty || dt == null) continue;
      final current = newestByFriend[friendId];
      if (current == null || dt.isAfter(current)) {
        newestByFriend[friendId] = dt;
      }
    }

    final friendsSnap = await userRef.collection('friends').get();
    for (final doc in friendsSnap.docs) {
      final d = doc.data();
      final patch = <String, dynamic>{};
      if (d['phone'] == null) patch['phone'] = '';
      final newest = newestByFriend[doc.id];
      if (d['lastActivityAt'] == null && newest != null) {
        patch['lastActivityAt'] = Timestamp.fromDate(newest);
      }
      if (patch.isNotEmpty) {
        ops.add((ref: doc.reference, data: patch, merge: true));
      }
    }

    // 5. Reminders: backfill sound/vibrate/snooze/weekdays defaults.
    final remindersSnap = await userRef.collection('reminders').get();
    for (final doc in remindersSnap.docs) {
      final d = doc.data();
      final patch = <String, dynamic>{};
      if (d['kind'] == null) patch['kind'] = 'notification';
      if (d['vibrate'] == null) patch['vibrate'] = true;
      if (d['snoozeMinutes'] == null) patch['snoozeMinutes'] = 10;
      if (d['soundLabel'] == null) patch['soundLabel'] = 'System default';
      if (d['weekdays'] == null) patch['weekdays'] = <int>[];
      if (patch.isNotEmpty) {
        ops.add((ref: doc.reference, data: patch, merge: true));
      }
    }

    // 6. Notes: backfill archived=false, isChecklist=false, checklist=[].
    final notesSnap = await userRef.collection('notes').get();
    for (final doc in notesSnap.docs) {
      final d = doc.data();
      final patch = <String, dynamic>{};
      if (d['archived'] == null) patch['archived'] = false;
      if (d['isChecklist'] == null) patch['isChecklist'] = false;
      if (d['checklist'] == null) patch['checklist'] = <Map<String, dynamic>>[];
      if (patch.isNotEmpty) {
        ops.add((ref: doc.reference, data: patch, merge: true));
      }
    }

    // Commit all document updates in batches of 400.
    for (var i = 0; i < ops.length; i += AppConstants.firestoreBatchSize) {
      final end = (i + AppConstants.firestoreBatchSize < ops.length)
          ? i + AppConstants.firestoreBatchSize
          : ops.length;
      final batch = _firestore.batch();
      for (var j = i; j < end; j++) {
        final op = ops[j];
        batch.set(op.ref, op.data, SetOptions(merge: op.merge));
      }
      await batch.commit();
    }

    // 7. Write schemaVersion 2 LAST so an interrupted run retries cleanly.
    await userRef.set(
      {'schemaVersion': AppConstants.currentSchemaVersion},
      SetOptions(merge: true),
    );
    return true;
  }
}
