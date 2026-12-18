import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/features/reminders/data/models/reminder.dart';

abstract interface class RemindersRepository {
  Stream<List<Reminder>> watchReminders(String uid);
  Future<String> saveReminder(String uid, Reminder reminder);
  Future<void> setEnabled(String uid, String reminderId, bool enabled);
  Future<void> restoreReminder(String uid, Reminder reminder);
  Future<void> deleteReminder(String uid, String reminderId);
}

class FirestoreRemindersRepository implements RemindersRepository {
  FirestoreRemindersRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _firestore.collection('users').doc(uid).collection('reminders');

  @override
  Stream<List<Reminder>> watchReminders(String uid) {
    return _col(uid).orderBy('dateTime', descending: false).snapshots().map(
          (snap) => snap.docs
              .map((doc) => Reminder.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<String> saveReminder(String uid, Reminder reminder) async {
    if (reminder.id.isEmpty) {
      final ref = await _col(uid).add({
        ...reminder.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return ref.id;
    } else {
      await _col(uid).doc(reminder.id).set(
            reminder.toMap(),
            SetOptions(merge: true),
          );
      return reminder.id;
    }
  }

  @override
  Future<void> setEnabled(String uid, String reminderId, bool enabled) async {
    await _col(uid).doc(reminderId).set(
      {'enabled': enabled},
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> restoreReminder(String uid, Reminder reminder) async {
    await _col(uid).doc(reminder.id).set({
      ...reminder.toMap(),
      'createdAt': reminder.createdAt != null
          ? Timestamp.fromDate(reminder.createdAt!)
          : FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteReminder(String uid, String reminderId) async {
    await _col(uid).doc(reminderId).delete();
  }
}
