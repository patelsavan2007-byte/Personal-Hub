import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';

class Todo {
  const Todo({
    required this.id,
    required this.title,
    this.details = '',
    this.due,
    this.important = false,
    this.done = false,
  });
  final String id;
  final String title;
  final String details;
  final DateTime? due;
  final bool important;
  final bool done;

  bool get overdue =>
      !done &&
      due != null &&
      due!.isBefore(DateHelpers.dateOnly(DateTime.now()));

  factory Todo.fromMap(String id, Map<String, dynamic> data) => Todo(
    id: id,
    title: data['title'] as String,
    details: data['body'] as String,
    important: data['pinned'] == true,
    done: data['done'] == true,
    due: DateTime.tryParse(data['dueDay']?.toString() ?? ''),
  );

  Map<String, dynamic> toMap() => {
    'kind': 'todo',
    'title': title,
    'body': details,
    'pinned': important,
    'done': done,
    'dueDay': due == null ? null : DateHelpers.toIsoDay(due!),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  static int compare(Todo a, Todo b) {
    if (a.done != b.done) return a.done ? 1 : -1;
    if (a.important != b.important) return a.important ? -1 : 1;
    final dateOrder = (a.due ?? DateTime(9999)).compareTo(
      b.due ?? DateTime(9999),
    );
    if (dateOrder != 0) return dateOrder;
    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  }
}

// A dedicated document kind keeps tasks inside existing per-user access rules,
// JSON backups and account deletion, separate from ordinary notes/checklists.
final todoStoreProvider = Provider((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) throw StateError('Sign in to access tasks');
  return ref
      .watch(firestoreProvider)
      .collection('users')
      .doc(uid)
      .collection('notes');
});

final todosProvider = StreamProvider.autoDispose<List<Todo>>((ref) {
  if (ref.watch(currentUserIdProvider) == null) return Stream.value(const []);
  return ref
      .watch(todoStoreProvider)
      .where('kind', isEqualTo: 'todo')
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs
                .map((doc) => Todo.fromMap(doc.id, doc.data()))
                .toList()
              ..sort(Todo.compare),
      );
});
