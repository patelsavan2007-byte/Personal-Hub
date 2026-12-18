import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/features/notes/data/models/note.dart';

abstract interface class NotesRepository {
  Stream<List<Note>> watchNotes(String uid);

  /// Creates or updates a note and returns its document ID.
  Future<String> saveNote(String uid, Note note);

  Future<void> deleteNote(String uid, String noteId);
}

class FirestoreNotesRepository implements NotesRepository {
  FirestoreNotesRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _firestore.collection('users').doc(uid).collection('notes');

  @override
  Stream<List<Note>> watchNotes(String uid) {
    return _col(uid).orderBy('updatedAt', descending: true).snapshots().map(
      (snap) {
        final notes =
            snap.docs.map((doc) => Note.fromMap(doc.id, doc.data())).toList();
        // Pinned notes always come first, preserving updatedAt order within each group.
        notes.sort((a, b) {
          if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
          final tA = a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final tB = b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return tB.compareTo(tA);
        });
        return notes;
      },
    );
  }

  @override
  Future<String> saveNote(String uid, Note note) async {
    if (note.id.isEmpty) {
      final ref = await _col(uid).add({
        ...note.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return ref.id;
    } else {
      await _col(uid).doc(note.id).set(
        {
          ...note.toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      return note.id;
    }
  }

  @override
  Future<void> deleteNote(String uid, String noteId) async {
    await _col(uid).doc(noteId).delete();
  }
}
