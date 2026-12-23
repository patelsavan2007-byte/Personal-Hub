import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/widgets/add_button.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';
import 'package:personal_hub/core/widgets/error_view.dart';
import 'package:personal_hub/core/widgets/loading_view.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/core/widgets/segmented_tabs.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/notes/data/models/note.dart';
import 'package:personal_hub/features/notes/presentation/providers/notes_providers.dart';
import 'package:personal_hub/features/notes/presentation/screens/note_editor_screen.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

enum _NoteFilter { all, pinned, checklists, archived }

/// Flat, list-first Notes screen with optional bordered grid view.
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _searchCtrl = TextEditingController();
  _NoteFilter _filter = _NoteFilter.all;
  bool _gridMode = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notesAsync = ref.watch(notesStreamProvider);
    final isOffline = ref.watch(isOfflineOrPendingProvider);
    final query = _searchCtrl.text.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        actions: [
          if (isOffline)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Center(child: OfflineChip()),
            ),
          IconButton(
            tooltip: _gridMode ? 'List view' : 'Grid view',
            icon: Icon(
              _gridMode ? Icons.view_agenda_outlined : Icons.grid_view_rounded,
            ),
            onPressed: () => setState(() => _gridMode = !_gridMode),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search notes',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                isDense: true,
                suffixIcon: query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SegmentedTabs<_NoteFilter>(
              options: const [
                (value: _NoteFilter.all, label: 'Notes'),
                (value: _NoteFilter.pinned, label: 'Pinned'),
                (value: _NoteFilter.checklists, label: 'Lists'),
                (value: _NoteFilter.archived, label: 'Archived'),
              ],
              selected: _filter,
              onChanged: (v) => setState(() => _filter = v),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: notesAsync.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(
                message: FailureMapper.fromException(e).message,
                onRetry: () => ref.invalidate(notesStreamProvider),
              ),
              data: (allNotes) {
                final filtered = allNotes.where((n) {
                  switch (_filter) {
                    case _NoteFilter.all:
                      if (n.archived) return false;
                    case _NoteFilter.pinned:
                      if (n.archived || !n.pinned) return false;
                    case _NoteFilter.checklists:
                      if (n.archived || !n.isChecklist) return false;
                    case _NoteFilter.archived:
                      if (!n.archived) return false;
                  }
                  if (query.isNotEmpty) {
                    final hay =
                        '${n.title} ${n.body} ${n.checklist.map((e) => e.text).join(' ')}'
                            .toLowerCase();
                    return hay.contains(query);
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.notes_rounded,
                    message: _filter == _NoteFilter.all && query.isEmpty
                        ? 'No notes yet'
                        : 'No notes match this filter.',
                    actionLabel: _filter == _NoteFilter.all && query.isEmpty
                        ? 'New note'
                        : null,
                    onAction: _filter == _NoteFilter.all && query.isEmpty
                        ? () => openNoteEditor(context)
                        : null,
                  );
                }

                if (_gridMode) {
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 0.95,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => _NoteGridCard(
                      note: filtered[i],
                      onTap: () => openNoteEditor(context, note: filtered[i]),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final note = filtered[i];
                    return _NoteListRow(
                      note: note,
                      onTap: () => openNoteEditor(context, note: note),
                      onArchive: () async {
                        final uid = ref.read(currentUserIdProvider);
                        if (uid == null) return;
                        await ref
                            .read(notesRepositoryProvider)
                            .setArchived(uid, note.id, !note.archived);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              note.archived ? 'Note unarchived' : 'Note archived',
                            ),
                            action: SnackBarAction(
                              label: 'Undo',
                              onPressed: () => ref
                                  .read(notesRepositoryProvider)
                                  .setArchived(uid, note.id, note.archived),
                            ),
                          ),
                        );
                      },
                      onDelete: () async {
                        final uid = ref.read(currentUserIdProvider);
                        if (uid == null) return;
                        await ref
                            .read(notesRepositoryProvider)
                            .deleteNote(uid, note.id);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Note deleted'),
                            action: SnackBarAction(
                              label: 'Undo',
                              onPressed: () => ref
                                  .read(notesRepositoryProvider)
                                  .restoreNote(uid, note),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: AddButton(
        label: 'New note',
        onPressed: () => openNoteEditor(
          context,
          startAsChecklist: _filter == _NoteFilter.checklists,
        ),
      ),
    );
  }
}

class _NoteListRow extends StatelessWidget {
  const _NoteListRow({
    required this.note,
    required this.onTap,
    required this.onArchive,
    required this.onDelete,
  });

  final Note note;
  final VoidCallback onTap;
  final VoidCallback onArchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final hasStrip = note.colorValue != 0;
    final preview = note.previewText.trim();

    return Dismissible(
      key: ValueKey(note.id),
      background: Container(
        color: AppColors.accent(context),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: AppConstants.space16),
        child: Icon(
          note.archived ? Icons.unarchive_outlined : Icons.archive_outlined,
          color: Colors.white,
        ),
      ),
      secondaryBackground: Container(
        color: AppColors.expense(context),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppConstants.space16),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onArchive();
          return false;
        }
        return true;
      },
      onDismissed: (_) => onDelete(),
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              bottom: BorderSide(color: AppColors.divider(context), width: 0.8),
              left: hasStrip
                  ? BorderSide(color: Color(note.colorValue), width: 4)
                  : BorderSide.none,
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            hasStrip ? 12 : 16,
            12,
            16,
            12,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (note.pinned) ...[
                          Icon(
                            Icons.push_pin_rounded,
                            size: 14,
                            color: AppColors.accent(context),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            note.title.isEmpty ? 'Untitled' : note.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    if (preview.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                note.updatedAt != null
                    ? DateHelpers.formatMonthDay(note.updatedAt!)
                    : '',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoteGridCard extends StatelessWidget {
  const _NoteGridCard({required this.note, required this.onTap});

  final Note note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasStrip = note.colorValue != 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
      child: Container(
        padding: const EdgeInsets.all(AppConstants.space12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(AppConstants.cardRadius),
          border: Border.all(
            color: hasStrip
                ? Color(note.colorValue)
                : AppColors.divider(context),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (note.pinned) ...[
                  Icon(Icons.push_pin_rounded,
                      size: 13, color: AppColors.accent(context)),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    note.title.isEmpty ? 'Untitled' : note.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                note.previewText,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (note.updatedAt != null)
              Text(
                DateHelpers.formatMonthDay(note.updatedAt!),
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}
