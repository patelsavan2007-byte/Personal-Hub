import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/color_picker.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/notes/data/models/note.dart';
import 'package:personal_hub/features/notes/presentation/providers/notes_providers.dart';

/// Opens the distraction-free Note Editor with debounced autosave.
Future<void> openNoteEditor(BuildContext context, {Note? note}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => NoteEditorScreen(existingNote: note),
    ),
  );
}

class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({super.key, this.existingNote});

  final Note? existingNote;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen>
    with WidgetsBindingObserver {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  late String _noteId;
  late int _colorValue;
  late bool _pinned;
  Timer? _debounce;
  bool _dirty = false;
  bool _saving = false;
  bool _deleted = false;
  String _status = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final n = widget.existingNote;
    _noteId = n?.id ?? '';
    _titleCtrl.text = n?.title ?? '';
    _bodyCtrl.text = n?.body ?? '';
    _colorValue = n?.colorValue ?? AppColors.notesTint.toARGB32();
    _pinned = n?.pinned ?? false;
    _status = n != null ? 'Saved' : '';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Flush unsaved edits immediately when the app goes to background.
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      unawaited(_flushSave());
    }
  }

  void _onChanged() {
    _dirty = true;
    setState(() => _status = 'Editing...');
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () {
      unawaited(_flushSave());
    });
  }

  Future<void> _flushSave() async {
    _debounce?.cancel();
    if (_deleted || !_dirty || _saving) return;
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    if (_noteId.isEmpty && title.isEmpty && body.isEmpty) {
      _dirty = false;
      return;
    }

    _saving = true;
    _dirty = false;
    if (mounted) setState(() => _status = 'Saving...');

    try {
      final savedId = await ref.read(notesRepositoryProvider).saveNote(
            uid,
            Note(
              id: _noteId,
              title: title,
              body: body,
              colorValue: _colorValue,
              pinned: _pinned,
            ),
          );
      _noteId = savedId;
      if (mounted) setState(() => _status = 'Saved');
    } catch (_) {
      _dirty = true;
      if (mounted) setState(() => _status = 'Offline');
    } finally {
      _saving = false;
    }
  }

  Future<void> _confirmDelete() async {
    if (_noteId.isEmpty) {
      _deleted = true;
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete note?'),
        content: const Text('This note will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    _deleted = true;
    _debounce?.cancel();
    final uid = ref.read(currentUserIdProvider);
    if (uid != null) {
      await ref.read(notesRepositoryProvider).deleteNote(uid, _noteId);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tint = Color(_colorValue);
    final bg = tint.withValues(alpha: isDark ? 0.14 : 0.08);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _flushSave();
        if (context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: _status.isEmpty
              ? null
              : Text(
                  _status,
                  style: theme.textTheme.bodySmall,
                ),
          actions: [
            IconButton(
              tooltip: _pinned ? 'Unpin note' : 'Pin note',
              icon: Icon(
                _pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                color: _pinned ? tint : null,
              ),
              onPressed: () {
                setState(() => _pinned = !_pinned);
                _onChanged();
              },
            ),
            IconButton(
              tooltip: 'Delete note',
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expenseRed),
              onPressed: _confirmDelete,
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppConstants.space16),
          child: Column(
            children: [
              TextField(
                controller: _titleCtrl,
                onChanged: (_) => _onChanged(),
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                style: theme.textTheme.headlineMedium,
                decoration: const InputDecoration(
                  hintText: 'Title',
                  counterText: '',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(height: AppConstants.space8),
              Expanded(
                child: TextField(
                  controller: _bodyCtrl,
                  onChanged: (_) => _onChanged(),
                  expands: true,
                  maxLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  textCapitalization: TextCapitalization.sentences,
                  style: theme.textTheme.bodyLarge,
                  decoration: const InputDecoration(
                    hintText: 'Start writing...',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppConstants.space8),
                  child: ColorPicker(
                    selectedColorValue: _colorValue,
                    onChanged: (v) {
                      setState(() => _colorValue = v);
                      _onChanged();
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
