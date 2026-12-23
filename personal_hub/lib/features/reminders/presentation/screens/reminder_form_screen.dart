import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/widgets/confirm_dialog.dart';
import 'package:personal_hub/core/widgets/section_title.dart';
import 'package:personal_hub/core/widgets/segmented_tabs.dart';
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
  late Set<int> _weekdays;
  late ReminderKind _kind;
  late String? _soundUri;
  late String _soundLabel;
  late bool _vibrate;
  late int _snoozeMinutes;
  bool _previewing = false;
  bool _saving = false;

  static const _dayChips = [
    (label: 'M', weekday: DateTime.monday),
    (label: 'T', weekday: DateTime.tuesday),
    (label: 'W', weekday: DateTime.wednesday),
    (label: 'T', weekday: DateTime.thursday),
    (label: 'F', weekday: DateTime.friday),
    (label: 'S', weekday: DateTime.saturday),
    (label: 'S', weekday: DateTime.sunday),
  ];

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl.text = e?.title ?? '';
    _noteCtrl.text = e?.note ?? '';
    _dateTime = e?.dateTime ?? DateTime.now().add(const Duration(minutes: 5));
    _repeat = e?.repeat ?? ReminderRepeat.none;
    _weekdays = (e?.weekdays.isNotEmpty == true
            ? e!.weekdays
            : <int>[_dateTime.weekday])
        .toSet();
    _kind = e?.kind ?? ReminderKind.notification;
    _soundUri = e?.soundUri;
    _soundLabel = e?.soundLabel ?? 'System default';
    _vibrate = e?.vibrate ?? true;
    _snoozeMinutes = e?.snoozeMinutes ?? 10;
  }

  @override
  void dispose() {
    ref.read(soundServiceProvider).stopPreview();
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

  Future<void> _pickSound() async {
    final soundService = ref.read(soundServiceProvider);
    await soundService.stopPreview();
    setState(() => _previewing = false);
    final picked = await soundService.pickSound(
      kind: _kind.name,
      currentUri: _soundUri,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _soundUri = picked.uri;
      _soundLabel = picked.label;
    });
  }

  Future<void> _togglePreview() async {
    final soundService = ref.read(soundServiceProvider);
    if (_previewing) {
      await soundService.stopPreview();
      if (mounted) setState(() => _previewing = false);
    } else {
      setState(() => _previewing = true);
      await soundService.previewSound(kind: _kind.name, uri: _soundUri);
    }
  }

  Reminder _buildDraft() {
    final sortedDays = _weekdays.toList()..sort();
    return Reminder(
      id: widget.existing?.id ?? '',
      title: _titleCtrl.text.trim(),
      note: _noteCtrl.text.trim(),
      dateTime: _dateTime,
      repeat: _repeat,
      weekdays: _repeat == ReminderRepeat.weekly ? sortedDays : const [],
      kind: _kind,
      soundUri: _soundUri,
      soundLabel: _soundLabel,
      vibrate: _vibrate,
      snoozeMinutes: _snoozeMinutes,
      enabled: true,
      linkedHabitId: widget.existing?.linkedHabitId,
    );
  }

  Future<void> _save() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a reminder title.')),
      );
      return;
    }
    if (_repeat == ReminderRepeat.weekly && _weekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one weekday.')),
      );
      return;
    }

    setState(() => _saving = true);
    await ref.read(soundServiceProvider).stopPreview();
    final failure = await ref
        .read(remindersControllerProvider.notifier)
        .saveReminder(_buildDraft());
    if (!mounted) return;
    setState(() => _saving = false);

    if (failure != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure.message)),
      );
      return;
    }

    await HapticFeedback.lightImpact();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final timeLabel = DateFormat('h:mm a').format(_dateTime);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit reminder' : 'Add reminder'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete reminder',
              icon: Icon(
                Icons.delete_outline_rounded,
                color: AppColors.expense(context),
              ),
              onPressed: () async {
                final ok = await showConfirmDialog(
                  context,
                  title: 'Delete reminder?',
                  message: 'Removes "${widget.existing!.title}".',
                  confirmLabel: 'Delete',
                  destructive: true,
                );
                if (!ok) return;
                await ref
                    .read(remindersControllerProvider.notifier)
                    .deleteReminder(widget.existing!.id);
                if (context.mounted) Navigator.of(context).pop();
              },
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
              hintText: 'Call Mom, Pay bill, Take medicine',
            ),
          ),
          const SizedBox(height: AppConstants.space8),
          TextField(
            controller: _noteCtrl,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
          ),
          const SizedBox(height: AppConstants.space16),
          const SectionTitle(title: 'Schedule'),
          const SizedBox(height: AppConstants.space8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(DateHelpers.formatShortDate(_dateTime)),
                ),
              ),
              const SizedBox(width: AppConstants.space8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule_rounded, size: 16),
                  label: Text(timeLabel),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.space16),
          const SectionTitle(title: 'Repeat'),
          const SizedBox(height: AppConstants.space8),
          SegmentedTabs<ReminderRepeat>(
            options: const [
              (value: ReminderRepeat.none, label: 'None'),
              (value: ReminderRepeat.daily, label: 'Daily'),
              (value: ReminderRepeat.weekly, label: 'Weekly'),
            ],
            selected: _repeat,
            onChanged: (v) => setState(() => _repeat = v),
          ),
          if (_repeat == ReminderRepeat.weekly) ...[
            const SizedBox(height: AppConstants.space8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _dayChips.map((chip) {
                final selected = _weekdays.contains(chip.weekday);
                return FilterChip(
                  label: Text(chip.label),
                  selected: selected,
                  onSelected: (on) {
                    setState(() {
                      if (on) {
                        _weekdays.add(chip.weekday);
                      } else {
                        _weekdays.remove(chip.weekday);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Alert type'),
          const SizedBox(height: AppConstants.space8),
          SegmentedTabs<ReminderKind>(
            options: const [
              (value: ReminderKind.notification, label: 'Notification'),
              (value: ReminderKind.ringtone, label: 'Ringtone'),
              (value: ReminderKind.alarm, label: 'Alarm'),
            ],
            selected: _kind,
            onChanged: (v) {
              setState(() {
                _kind = v;
                _previewing = false;
              });
              ref.read(soundServiceProvider).stopPreview();
            },
          ),
          const SizedBox(height: AppConstants.space8),
          Text(
            switch (_kind) {
              ReminderKind.notification =>
                'Shows a pop-up alert. Respects silent and Do Not Disturb mode.',
              ReminderKind.ringtone =>
                'Uses a ringtone sound channel. Respects silent and Do Not Disturb mode.',
              ReminderKind.alarm =>
                'Full-screen alarm with snooze and dismiss. If the selected sound cannot be copied from system storage, the bundled alarm tone is used.',
            },
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppConstants.space16),
          const SectionTitle(title: 'Sound'),
          const SizedBox(height: AppConstants.space8),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(AppConstants.cardRadius),
              border: Border.all(color: AppColors.divider(context)),
            ),
            child: ListTile(
              leading: const Icon(Icons.music_note_rounded),
              title: Text(_soundLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: const Text('Tap to choose device sound'),
              trailing: IconButton(
                tooltip: _previewing ? 'Stop preview' : 'Preview sound',
                icon: Icon(
                  _previewing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                ),
                onPressed: _togglePreview,
              ),
              onTap: _pickSound,
            ),
          ),
          const SizedBox(height: AppConstants.space8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Vibrate'),
            value: _vibrate,
            onChanged: (v) => setState(() => _vibrate = v),
          ),
          if (_kind == ReminderKind.alarm) ...[
            const SizedBox(height: AppConstants.space8),
            DropdownButtonFormField<int>(
              initialValue: _snoozeMinutes,
              decoration: const InputDecoration(labelText: 'Snooze duration'),
              items: const [5, 10, 15, 30]
                  .map(
                    (m) => DropdownMenuItem(
                      value: m,
                      child: Text('$m minutes'),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _snoozeMinutes = v);
              },
            ),
          ],
          const SizedBox(height: AppConstants.space16),
          OutlinedButton.icon(
            onPressed: () async {
              await ref
                  .read(reminderSchedulerProvider)
                  .sendTestIn10Seconds(_buildDraft());
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Test alert scheduled in 10 seconds.')),
              );
            },
            icon: const Icon(Icons.timer_outlined),
            label: const Text('Send test reminder in 10 seconds'),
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
