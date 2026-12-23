import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/formatters.dart';
import 'package:personal_hub/core/widgets/color_picker.dart';
import 'package:personal_hub/core/widgets/confirm_dialog.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/notes/data/models/note.dart';
import 'package:personal_hub/features/notes/presentation/providers/notes_providers.dart';
import 'package:share_plus/share_plus.dart';

Future<void> openNoteEditor(
  BuildContext context, {
  Note? note,
  bool startAsChecklist = false,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => NoteEditorScreen(
        existingNote: note,
        startAsChecklist: startAsChecklist,
      ),
    ),
  );
}

class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.existingNote,
    this.startAsChecklist = false,
  });

  final Note? existingNote;
  final bool startAsChecklist;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen>
    with WidgetsBindingObserver {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  final _newItemCtrl = TextEditingController();

  late String _noteId;
  late int _colorValue;
  late bool _pinned;
  late bool _archived;
  late bool _isChecklist;
  late List<ChecklistItem> _checklist;
  late DateTime? _updatedAt;

  Timer? _debounce;
  bool _dirty = false;
  bool _saving = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final e = widget.existingNote;
    _noteId = e?.id ?? '';
    _titleCtrl.text = e?.title ?? '';
    _bodyCtrl.text = e?.body ?? '';
    _colorValue = e?.colorValue ?? 0;
    _pinned = e?.pinned ?? false;
    _archived = e?.archived ?? false;
    _isChecklist = e?.isChecklist ?? widget.startAsChecklist;
    _checklist = List<ChecklistItem>.from(e?.checklist ?? const []);
    _updatedAt = e?.updatedAt;

    _titleCtrl.addListener(_markDirtyAndSchedule);
    _bodyCtrl.addListener(_markDirtyAndSchedule);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _newItemCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      unawaited(_flushSave());
    }
  }

  void _markDirtyAndSchedule() {
    if (!_dirty && mounted) {
      setState(() => _dirty = true);
    } else {
      _dirty = true;
    }
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () {
      unawaited(_flushSave());
    });
  }

  bool get _hasContent =>
      _titleCtrl.text.trim().isNotEmpty ||
      _bodyCtrl.text.trim().isNotEmpty ||
      _checklist.isNotEmpty;

  Future<void> _flushSave() async {
    _debounce?.cancel();
    if (_deleting || !_dirty || (!_hasContent && _noteId.isEmpty)) return;
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    _dirty = false;
    if (mounted) setState(() => _saving = true);

    final note = Note(
      id: _noteId,
      title: _titleCtrl.text.trim(),
      body: _bodyCtrl.text,
      colorValue: _colorValue,
      pinned: _pinned,
      archived: _archived,
      isChecklist: _isChecklist,
      checklist: _checklist,
    );

    try {
      final savedId =
          await ref.read(notesRepositoryProvider).saveNote(uid, note);
      _noteId = savedId;
      _updatedAt = DateTime.now();
    } catch (_) {
      _dirty = true;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toggleChecklistMode() {
    setState(() {
      if (_isChecklist) {
        final text = _checklist
            .map((c) => '${c.done ? "[x]" : "[ ]"} ${c.text}')
            .join('\n');
        _bodyCtrl.text = text;
        _isChecklist = false;
      } else {
        final lines = _bodyCtrl.text
            .split('\n')
            .map((l) => l.trim())
            .where((l) => l.isNotEmpty)
            .toList();
        _checklist = lines.map((l) {
          if (l.startsWith('[x] ')) {
            return ChecklistItem(text: l.substring(4), done: true);
          }
          if (l.startsWith('[ ] ')) {
            return ChecklistItem(text: l.substring(4), done: false);
          }
          return ChecklistItem(text: l);
        }).toList();
        _isChecklist = true;
      }
    });
    _markDirtyAndSchedule();
  }

  void _addChecklistItem() {
    final text = _newItemCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _checklist.add(ChecklistItem(text: text));
      _sortCheckedToBottom();
      _newItemCtrl.clear();
    });
    _markDirtyAndSchedule();
  }

  void _sortCheckedToBottom() {
    final unchecked = _checklist.where((c) => !c.done).toList();
    final checked = _checklist.where((c) => c.done).toList();
    _checklist = [...unchecked, ...checked];
  }

  void _pickColor() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.space16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Strip color', style: Theme.of(ctx).textTheme.titleLarge),
                  TextButton(
                    onPressed: () {
                      setState(() => _colorValue = 0);
                      _markDirtyAndSchedule();
                      Navigator.of(ctx).pop();
                    },
                    child: const Text('None'),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.space8),
              ColorPicker(
                selectedColorValue: _colorValue,
                onChanged: (v) {
                  setState(() => _colorValue = v);
                  _markDirtyAndSchedule();
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  int _computeWordCount() {
    final source = _isChecklist
        ? '${_titleCtrl.text} ${_checklist.map((e) => e.text).join(' ')}'
        : '${_titleCtrl.text} ${_bodyCtrl.text}';
    return AppFormatters.wordCount(source);
  }

  @override
  Widget build(BuildContext context) {
    final words = _computeWordCount();
    final editedStr = _updatedAt != null
        ? 'Edited ${DateHelpers.formatEdited(_updatedAt!)}'
        : 'New note';
    final statusStr = _saving ? 'Saving...' : '$editedStr, $words words';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _flushSave();
        if (context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () async {
              await _flushSave();
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
          actions: [
            IconButton(
              tooltip: _pinned ? 'Unpin' : 'Pin',
              icon: Icon(
                _pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                color: _pinned ? AppColors.accent(context) : null,
              ),
              onPressed: () {
                setState(() => _pinned = !_pinned);
                _markDirtyAndSchedule();
              },
            ),
            IconButton(
              tooltip: 'Color',
              icon: Icon(
                Icons.palette_outlined,
                color: _colorValue != 0 ? Color(_colorValue) : null,
              ),
              onPressed: _pickColor,
            ),
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'checklist') {
                  _toggleChecklistMode();
                } else if (v == 'archive') {
                  setState(() => _archived = !_archived);
                  if (_archived) _pinned = false;
                  _dirty = true;
                  await _flushSave();
                } else if (v == 'share') {
                  final text = _isChecklist
                      ? '${_titleCtrl.text}\n${_checklist.map((e) => '- [${e.done ? 'x' : ' '}] ${e.text}').join('\n')}'
                      : '${_titleCtrl.text}\n\n${_bodyCtrl.text}';
                  await SharePlus.instance.share(ShareParams(text: text.trim()));
                } else if (v == 'words') {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$words words')),
                  );
                } else if (v == 'delete') {
                  final ok = await showConfirmDialog(
                    context,
                    title: 'Delete note?',
                    message: 'This note will be permanently removed.',
                    confirmLabel: 'Delete',
                    destructive: true,
                  );
                  if (!ok) return;
                  _deleting = true;
                  _debounce?.cancel();
                  final uid = ref.read(currentUserIdProvider);
                  if (uid != null && _noteId.isNotEmpty) {
                    await ref
                        .read(notesRepositoryProvider)
                        .deleteNote(uid, _noteId);
                  }
                  if (context.mounted) Navigator.of(context).pop();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'checklist',
                  child: Text(
                    _isChecklist ? 'Switch to text note' : 'Switch to checklist',
                  ),
                ),
                PopupMenuItem(
                  value: 'archive',
                  child: Text(_archived ? 'Unarchive' : 'Archive'),
                ),
                const PopupMenuItem(value: 'share', child: Text('Share')),
                const PopupMenuItem(value: 'words', child: Text('Word count')),
                if (_noteId.isNotEmpty)
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            if (_colorValue != 0)
              Container(height: 3, color: Color(_colorValue)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.space16,
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _titleCtrl,
                      maxLength: 120,
                      textCapitalization: TextCapitalization.sentences,
                      style: Theme.of(context).textTheme.headlineMedium,
                      decoration: const InputDecoration(
                        hintText: 'Title',
                        counterText: '',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                    Expanded(
                      child: _isChecklist
                          ? _buildChecklist()
                          : TextField(
                              controller: _bodyCtrl,
                              maxLines: null,
                              expands: true,
                              textAlignVertical: TextAlignVertical.top,
                              textCapitalization: TextCapitalization.sentences,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(fontSize: 16),
                              decoration: const InputDecoration(
                                hintText: 'Start writing',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border:
                    Border(top: BorderSide(color: AppColors.divider(context))),
              ),
              child: SafeArea(
                top: false,
                child: Text(
                  statusStr,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChecklist() {
    return Column(
      children: [
        Expanded(
          child: ReorderableListView.builder(
            itemCount: _checklist.length,
            onReorderItem: (oldIndex, newIndex) {
              setState(() {
                final item = _checklist.removeAt(oldIndex);
                _checklist.insert(newIndex, item);
              });
              _markDirtyAndSchedule();
            },
            itemBuilder: (_, i) {
              final item = _checklist[i];
              return ListTile(
                key: ValueKey('chk_${i}_${item.text}'),
                contentPadding: EdgeInsets.zero,
                leading: Checkbox(
                  value: item.done,
                  onChanged: (val) {
                    setState(() {
                      _checklist[i] = item.copyWith(done: val ?? false);
                      _sortCheckedToBottom();
                    });
                    _markDirtyAndSchedule();
                  },
                ),
                title: Text(
                  item.text,
                  style: TextStyle(
                    decoration: item.done ? TextDecoration.lineThrough : null,
                    color: item.done ? AppColors.secondaryText(context) : null,
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () {
                    setState(() => _checklist.removeAt(i));
                    _markDirtyAndSchedule();
                  },
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: TextField(
            controller: _newItemCtrl,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _addChecklistItem(),
            decoration: InputDecoration(
              hintText: 'Add checklist item',
              suffixIcon: IconButton(
                icon: const Icon(Icons.add_rounded),
                onPressed: _addChecklistItem,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
