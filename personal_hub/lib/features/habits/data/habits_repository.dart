import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';

abstract interface class HabitsRepository {
  Stream<List<Habit>> watchHabits(String uid);
  Stream<List<HabitLog>> watchLogs(String uid);
  Future<void> saveHabit(String uid, Habit habit);
  Future<void> toggleHabitDone(String uid, String habitId, DateTime date, bool done);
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
    return _habitsCol(uid)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => Habit.fromMap(doc.id, doc.data()))
              .where((h) => !h.archived)
              .toList(),
        );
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
  Future<void> saveHabit(String uid, Habit habit) async {
    final safeName = habit.name.trim();
    final clamped = safeName.length <= 120 ? safeName : safeName.substring(0, 120);
    if (habit.id.isEmpty) {
      await _habitsCol(uid).add({
        ...habit.copyWith(name: clamped).toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await _habitsCol(uid).doc(habit.id).set(
        habit.copyWith(name: clamped).toMap(),
        SetOptions(merge: true),
      );
    }
  }

  @override
  Future<void> toggleHabitDone(
    String uid,
    String habitId,
    DateTime date,
    bool done,
  ) async {
    final docId = HabitLog.docId(habitId, date);
    await _logsCol(uid).doc(docId).set({
      'habitId': habitId,
      'dateKey': DateHelpers.toIsoDay(date),
      'done': done,
    });
  }

  @override
  Future<void> deleteHabitWithLogs(String uid, String habitId) async {
    // Delete associated habit logs in batches of 400.
    while (true) {
      final snap = await _logsCol(uid)
          .where('habitId', isEqualTo: habitId)
          .limit(400)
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
