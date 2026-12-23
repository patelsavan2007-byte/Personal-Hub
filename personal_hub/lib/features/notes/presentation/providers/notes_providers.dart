import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/notes/data/models/note.dart';
import 'package:personal_hub/features/notes/data/notes_repository.dart';

final notesRepositoryProvider = Provider<NotesRepository>(
  (ref) => FirestoreNotesRepository(ref.watch(firestoreProvider)),
);

final notesStreamProvider = StreamProvider<List<Note>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(notesRepositoryProvider).watchNotes(uid);
});

final pinnedNotesProvider = Provider<List<Note>>((ref) {
  final notes = ref.watch(notesStreamProvider).asData?.value ?? const [];
  return notes.where((n) => n.pinned && !n.archived).toList();
});

final recentActiveNotesProvider = Provider<List<Note>>((ref) {
  final notes = ref.watch(notesStreamProvider).asData?.value ?? const [];
  final active = notes.where((n) => !n.archived).toList();
  return active.take(3).toList();
});
