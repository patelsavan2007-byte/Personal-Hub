import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';

abstract interface class HabitsRepository {
  Stream<List<Habit>> watchHabits(String uid);
  Stream<List<HabitLog>> watchLogs(String uid);
  Future<String> saveHabit(String uid, Habit habit);
  Future<void> setArchived(String uid, String habitId, bool archived);
  Future<void> reorderHabits(String uid, List<Habit> orderedHabits);
  Future<void> saveLog(
    String uid, {
    required String habitId,
    required DateTime date,
    required HabitLogStatus status,
    double? value,
  });
  Future<void> deleteHabitWithLogs(String uid, String habitId);
}

class FirestoreHabitsRepository implements HabitsRepository {
  FirestoreHabitsRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _habitsCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('habits');

  CollectionReference<Map<String, dynamic>> _logsCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('habitLogs');

  @override
  Stream<List<Habit>> watchHabits(String uid) {
    return _habitsCol(uid).snapshots().map((snap) {
      final list = snap.docs
          .map((doc) => Habit.fromMap(doc.id, doc.data()))
          .toList()
        ..sort((a, b) {
          final byOrder = a.sortOrder.compareTo(b.sortOrder);
          if (byOrder != 0) return byOrder;
          final tA = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final tB = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return tA.compareTo(tB);
        });
      return list;
    });
  }

  @override
  Stream<List<HabitLog>> watchLogs(String uid) {
    return _logsCol(uid).snapshots().map(
          (snap) => snap.docs
              .map((doc) => HabitLog.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<String> saveHabit(String uid, Habit habit) async {
    if (habit.id.isEmpty) {
      final ref = await _habitsCol(uid).add({
        ...habit.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return ref.id;
    } else {
      await _habitsCol(uid).doc(habit.id).set(
            habit.toMap(),
            SetOptions(merge: true),
          );
      return habit.id;
    }
  }

  @override
  Future<void> setArchived(String uid, String habitId, bool archived) async {
    await _habitsCol(uid).doc(habitId).set(
      {'archived': archived},
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> reorderHabits(String uid, List<Habit> orderedHabits) async {
    final batch = _firestore.batch();
    for (var i = 0; i < orderedHabits.length; i++) {
      batch.set(
        _habitsCol(uid).doc(orderedHabits[i].id),
        {'sortOrder': i},
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  @override
  Future<void> saveLog(
    String uid, {
    required String habitId,
    required DateTime date,
    required HabitLogStatus status,
    double? value,
  }) async {
    final docId = HabitLog.docId(habitId, date);
    final log = HabitLog(
      id: docId,
      habitId: habitId,
      dateKey: DateHelpers.toIsoDay(date),
      status: status,
      value: value,
    );
    await _logsCol(uid).doc(docId).set(log.toMap());
  }

  @override
  Future<void> deleteHabitWithLogs(String uid, String habitId) async {
    while (true) {
      final snap = await _logsCol(uid)
          .where('habitId', isEqualTo: habitId)
          .limit(AppConstants.firestoreBatchSize)
          .get();
      if (snap.docs.isEmpty) break;
      final batch = _firestore.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
    await _habitsCol(uid).doc(habitId).delete();
  }
}
