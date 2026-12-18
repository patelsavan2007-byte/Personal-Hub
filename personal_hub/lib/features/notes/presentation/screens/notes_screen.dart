import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';
import 'package:personal_hub/core/widgets/error_view.dart';
import 'package:personal_hub/core/widgets/loading_view.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/features/notes/presentation/providers/notes_providers.dart';
import 'package:personal_hub/features/notes/presentation/screens/note_editor_screen.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

/// Notes tab with client-side search and a 2-column colored grid (pinned first).
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final notesAsync = ref.watch(notesStreamProvider);
    final isOffline = ref.watch(isOfflineOrPendingProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        actions: [
          if (isOffline)
            const Padding(
              padding: EdgeInsets.only(right: AppConstants.space16),
              child: Center(child: OfflineChip()),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.space16,
              AppConstants.space8,
              AppConstants.space16,
              AppConstants.space8,
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search notes...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: notesAsync.when(
              loading: () => const LoadingView(),
              error: (err, _) => ErrorView(
                message: FailureMapper.fromException(err).message,
                onRetry: () => ref.invalidate(notesStreamProvider),
              ),
              data: (notes) {
                final filtered = _query.isEmpty
                    ? notes
                    : notes
                        .where(
                          (n) =>
                              n.title.toLowerCase().contains(_query) ||
                              n.body.toLowerCase().contains(_query),
                        )
                        .toList();

                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.sticky_note_2_outlined,
                    accentColor: AppColors.notesTint,
                    message: _query.isEmpty
                        ? 'Your notes will live here.'
                        : 'No notes match "$_query".',
                    actionLabel: _query.isEmpty ? 'New note' : null,
                    onAction: _query.isEmpty ? () => openNoteEditor(context) : null,
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.space16,
                    AppConstants.space8,
                    AppConstants.space16,
                    96,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppConstants.space12,
                    mainAxisSpacing: AppConstants.space12,
                    childAspectRatio: 0.92,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final note = filtered[index];
                    final tint = Color(note.colorValue);
                    return AppCard(
                      backgroundColor: tint.withValues(alpha: isDark ? 0.18 : 0.12),
                      onTap: () => openNoteEditor(context, note: note),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  note.title.isEmpty ? 'Untitled' : note.title,
                                  style: theme.textTheme.titleMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (note.pinned)
                                Icon(Icons.push_pin_rounded, size: 16, color: tint),
                            ],
                          ),
                          const SizedBox(height: AppConstants.space8),
                          Expanded(
                            child: Text(
                              note.body.isEmpty ? 'No content' : note.body,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.textTheme.bodySmall?.color,
                              ),
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (note.updatedAt != null) ...[
                            const SizedBox(height: AppConstants.space8),
                            Text(
                              DateHelpers.formatShortDate(note.updatedAt!),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
