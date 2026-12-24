import 'dart:convert';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/features/import_export/data/backup_repository.dart';
import 'package:personal_hub/features/import_export/domain/backup_codec.dart';
import 'package:personal_hub/features/notes/data/notes_repository.dart';
import 'package:personal_hub/features/todos/todo_data.dart';

void main() {
  test('Tasks remain distinct from notes and survive backup with their local due day', () async {
    final db = FakeFirebaseFirestore();
    final task = Todo(
      id: 't',
      title: 'Study',
      details: 'Biology',
      due: DateTime(2026, 12, 24),
      important: true,
      done: true,
    );
    final notes = db.collection('users').doc('me').collection('notes');
    await notes.doc('t').set(task.toMap());
    await notes.doc('n').set({
      'title': 'Regular note',
      'body': '',
      'pinned': false,
      'updatedAt': DateTime.now(),
    });
    final plain = await FirestoreNotesRepository(db).watchNotes('me').first;
    expect(plain.single.title, 'Regular note');
    final repo = BackupRepository(db);
    final json = BackupCodec.encodeBackup(
      userMeta: {},
      collections: await repo.fetchAllCollections('me'),
    );
    final row = BackupCodec.decodeAndValidate(json).collections['notes']!
        .firstWhere((d) => d.id == 't');
    final restored = Todo.fromMap(row.id, row.data);
    expect(restored.done, isTrue);
    expect(restored.important, isTrue);
    expect(restored.due, task.due);
    final csv = await repo.buildCsvExport(
      uid: 'me',
      selectedCollections: {'todos'},
      dateStamp: 'today',
    );
    expect(utf8.decode(csv.bytes), contains('Study'));
    expect(utf8.decode(csv.bytes), isNot(contains('Regular note')));
  });
}
