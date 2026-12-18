import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/features/reminders/data/models/reminder.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';

Future<void> openReminderForm(BuildContext context, {Reminder? reminder}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => ReminderFormScreen(existing: reminder),
    ),
  );
}

class ReminderFormScreen extends ConsumerStatefulWidget {
  const ReminderFormScreen({super.key, this.existing});

  final Reminder? existing;

  @override
  ConsumerState<ReminderFormScreen> createState() => _ReminderFormScreenState();
}

class _ReminderFormScreenState extends ConsumerState<ReminderFormScreen> {
  final _titleCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  late DateTime _dateTime;
  late ReminderRepeat _repeat;
  late ReminderKind _kind;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl.text = e?.title ?? '';
    _noteCtrl.text = e?.note ?? '';
    _dateTime = e?.dateTime ?? DateTime.now().add(const Duration(minutes: 5));
    _repeat = e?.repeat ?? ReminderRepeat.none;
    _kind = e?.kind ?? ReminderKind.notification;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked == null) return;
    setState(() {
      _dateTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _dateTime.hour,
        _dateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (picked == null) return;
    setState(() {
      _dateTime = DateTime(
        _dateTime.year,
        _dateTime.month,
        _dateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a reminder title.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    final reminder = Reminder(
      id: widget.existing?.id ?? '',
      title: title,
      note: _noteCtrl.text.trim(),
      dateTime: _dateTime,
      repeat: _repeat,
      kind: _kind,
      enabled: true,
    );

    final failure = await ref
        .read(remindersControllerProvider.notifier)
        .saveReminder(reminder);
    if (!mounted) return;
    setState(() => _saving = false);

    if (failure != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failure.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    await HapticFeedback.lightImpact();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    await ref.read(remindersControllerProvider.notifier).deleteReminder(existing.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeLabel = DateFormat('hh:mm a').format(_dateTime);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit reminder' : 'Add reminder'),
        actions: [
          if (_isEditing)
            IconButton(
              onPressed: _delete,
              tooltip: 'Delete reminder',
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expenseRed),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.space16),
        children: [
          TextField(
            controller: _titleCtrl,
            maxLength: 120,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Title',
              hintText: 'e.g. Call Mom or Take medicine',
            ),
          ),
          const SizedBox(height: AppConstants.space12),
          TextField(
            controller: _noteCtrl,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
            ),
          ),
          const SizedBox(height: AppConstants.space16),
          Text('When', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.space8),
          Row(
            children: [
              ActionChip(
                avatar: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text(DateHelpers.formatShortDate(_dateTime)),
                onPressed: _pickDate,
              ),
              const SizedBox(width: AppConstants.space12),
              ActionChip(
                avatar: const Icon(Icons.schedule_rounded, size: 16),
                label: Text(timeLabel),
                onPressed: _pickTime,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.space24),
          Text('Repeat', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.space8),
          SegmentedButton<ReminderRepeat>(
            segments: const [
              ButtonSegment(value: ReminderRepeat.none, label: Text('None')),
              ButtonSegment(value: ReminderRepeat.daily, label: Text('Daily')),
            ],
            selected: {_repeat},
            onSelectionChanged: (sel) => setState(() => _repeat = sel.first),
          ),
          const SizedBox(height: AppConstants.space24),
          Text('Alert type', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.space8),
          SegmentedButton<ReminderKind>(
            segments: const [
              ButtonSegment(
                value: ReminderKind.notification,
                label: Text('Notification'),
                icon: Icon(Icons.notifications_rounded),
              ),
              ButtonSegment(
                value: ReminderKind.alarm,
                label: Text('Alarm'),
                icon: Icon(Icons.alarm_rounded),
              ),
            ],
            selected: {_kind},
            onSelectionChanged: (sel) => setState(() => _kind = sel.first),
          ),
          const SizedBox(height: AppConstants.space8),
          Text(
            _kind == ReminderKind.alarm
                ? 'Rings loudly with a full-screen screen, Snooze 10m, and Dismiss.'
                : 'Shows a normal pop-up notification at the exact time.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.space16),
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving...' : 'Save reminder'),
          ),
        ),
      ),
    );
  }
}
