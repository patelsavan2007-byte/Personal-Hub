import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/color_picker.dart';
import 'package:personal_hub/core/widgets/confirm_dialog.dart';
import 'package:personal_hub/core/widgets/icon_picker.dart';
import 'package:personal_hub/core/widgets/section_title.dart';
import 'package:personal_hub/core/widgets/segmented_tabs.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';
import 'package:personal_hub/features/habits/presentation/providers/habits_providers.dart';
import 'package:personal_hub/features/reminders/data/models/reminder.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';

/// Prompts "Yes or No" vs "Measurable", then opens the habit form.
Future<void> askHabitTypeAndOpenForm(BuildContext context) async {
  final picked = await showDialog<HabitType>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('New habit type'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.cardRadius),
              side: BorderSide(color: AppColors.divider(ctx)),
            ),
            leading: Icon(Icons.check_box_outlined, color: AppColors.accent(ctx)),
            title: const Text('Yes or No'),
            subtitle: const Text('Example: Did you exercise today?'),
            onTap: () => Navigator.of(ctx).pop(HabitType.yesno),
          ),
          const SizedBox(height: AppConstants.space8),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.cardRadius),
              side: BorderSide(color: AppColors.divider(ctx)),
            ),
            leading: Icon(Icons.straighten_rounded, color: AppColors.accent(ctx)),
            title: const Text('Measurable'),
            subtitle: const Text('Example: How many pages did you read?'),
            onTap: () => Navigator.of(ctx).pop(HabitType.measurable),
          ),
        ],
      ),
    ),
  );
  if (picked == null || !context.mounted) return;
  await openHabitForm(context, initialType: picked);
}

/// Opens the Add/Edit Habit full-screen form.
Future<void> openHabitForm(
  BuildContext context, {
  Habit? habit,
  HabitType initialType = HabitType.yesno,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => HabitFormScreen(
        existingHabit: habit,
        initialType: habit?.type ?? initialType,
      ),
    ),
  );
}

enum _FreqMode { daily, weekdays, timesPerWeek }

class HabitFormScreen extends ConsumerStatefulWidget {
  const HabitFormScreen({
    super.key,
    this.existingHabit,
    this.initialType = HabitType.yesno,
  });

  final Habit? existingHabit;
  final HabitType initialType;

  @override
  ConsumerState<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends ConsumerState<HabitFormScreen> {
  final _nameController = TextEditingController();
  final _unitController = TextEditingController();
  final _targetController = TextEditingController();
  final _noteController = TextEditingController();

  late HabitType _type;
  late TargetKind _targetKind;
  late int _iconCode;
  late int _colorValue;
  late Set<int> _days;
  late _FreqMode _freqMode;
  int _timesPerWeek = 3;
  bool _reminderEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 8, minute: 0);
  String? _linkedReminderId;
  bool _saving = false;

  static const _dayChips = [
    (label: 'S', weekday: DateTime.sunday),
    (label: 'M', weekday: DateTime.monday),
    (label: 'T', weekday: DateTime.tuesday),
    (label: 'W', weekday: DateTime.wednesday),
    (label: 'T', weekday: DateTime.thursday),
    (label: 'F', weekday: DateTime.friday),
    (label: 'S', weekday: DateTime.saturday),
  ];

  bool get _isEditing => widget.existingHabit != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingHabit;
    _type = existing?.type ?? widget.initialType;
    _targetKind = existing?.targetKind ?? TargetKind.atLeast;
    _nameController.text = existing?.name ?? '';
    _unitController.text = existing?.unit ?? '';
    _targetController.text =
        existing != null ? _formatDouble(existing.targetValue) : '1';
    _noteController.text = existing?.note ?? '';
    _iconCode = existing?.iconCode ?? Icons.check_circle_rounded.codePoint;
    _colorValue = existing?.colorValue ?? AppColors.itemPalette[8].toARGB32();
    _days = (existing?.days ?? const [1, 2, 3, 4, 5, 6, 7]).toSet();
    _freqMode = _days.length == 7 ? _FreqMode.daily : _FreqMode.weekdays;
    _timesPerWeek = _days.length.clamp(1, 7);

    if (existing != null) {
      final reminders = ref.read(remindersStreamProvider).asData?.value ?? const [];
      final linked =
          reminders.where((r) => r.linkedHabitId == existing.id).firstOrNull;
      if (linked != null) {
        _linkedReminderId = linked.id;
        _reminderEnabled = linked.enabled;
        _reminderTime = TimeOfDay(
          hour: linked.dateTime.hour,
          minute: linked.dateTime.minute,
        );
      }
    }
  }

  String _formatDouble(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    _nameController.dispose();
    _unitController.dispose();
    _targetController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _applyTimesPerWeek(int n) {
    final safe = n.clamp(1, 7);
    const presets = <int, List<int>>{
      1: [1],
      2: [1, 4],
      3: [1, 3, 5],
      4: [1, 2, 4, 6],
      5: [1, 2, 3, 4, 5],
      6: [1, 2, 3, 4, 5, 6],
      7: [1, 2, 3, 4, 5, 6, 7],
    };
    setState(() {
      _timesPerWeek = safe;
      _days = (presets[safe] ?? const [1, 2, 3, 4, 5, 6, 7]).toSet();
    });
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showMsg('Enter a habit name.');
      return;
    }
    if (_days.isEmpty) {
      _showMsg('Select at least one day of the week.');
      return;
    }
    var targetVal = 1.0;
    if (_type == HabitType.measurable) {
      final parsed = double.tryParse(_targetController.text.trim());
      if (parsed == null || parsed <= 0) {
        _showMsg('Enter a target value greater than 0.');
        return;
      }
      targetVal = parsed;
    }

    setState(() => _saving = true);
    final sortedDays = _days.toList()..sort();
    final existing = widget.existingHabit;
    final nextSortOrder = existing?.sortOrder ??
        (ref.read(habitsStreamProvider).asData?.value.length ?? 0);

    final habit = Habit(
      id: existing?.id ?? '',
      name: name,
      type: _type,
      unit: _type == HabitType.measurable ? _unitController.text.trim() : '',
      targetValue: targetVal,
      targetKind: _targetKind,
      iconCode: _iconCode,
      colorValue: _colorValue,
      days: sortedDays,
      archived: existing?.archived ?? false,
      sortOrder: nextSortOrder,
      note: _noteController.text.trim(),
    );

    final result = await ref.read(habitsControllerProvider.notifier).saveHabit(habit);
    if (result.failure != null) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMsg(result.failure!.message);
      return;
    }

    final savedHabitId = result.id;
    final uid = ref.read(currentUserIdProvider);
    if (savedHabitId != null && uid != null) {
      await _syncLinkedReminder(uid, savedHabitId, name, sortedDays);
    }

    if (!mounted) return;
    setState(() => _saving = false);
    await HapticFeedback.lightImpact();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _syncLinkedReminder(
    String uid,
    String habitId,
    String habitName,
    List<int> sortedDays,
  ) async {
    final repo = ref.read(remindersRepositoryProvider);
    final remId = _linkedReminderId ?? 'habit_rem_$habitId';
    if (_reminderEnabled) {
      final now = DateTime.now();
      var scheduled = DateTime(
        now.year,
        now.month,
        now.day,
        _reminderTime.hour,
        _reminderTime.minute,
      );
      if (!scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
      final isDaily = sortedDays.length == 7;
      final reminder = Reminder(
        id: remId,
        title: habitName,
        note: 'Habit reminder',
        dateTime: scheduled,
        repeat: isDaily ? ReminderRepeat.daily : ReminderRepeat.weekly,
        weekdays: isDaily ? const [] : sortedDays,
        kind: ReminderKind.notification,
        enabled: true,
        linkedHabitId: habitId,
      );
      await repo.saveReminder(uid, reminder);
    } else if (_linkedReminderId != null) {
      await repo.setEnabled(uid, _linkedReminderId!, false);
    }
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existingHabit;
    if (existing == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete habit?',
      message: 'This removes "${existing.name}" and its entire completion history.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;
    final uid = ref.read(currentUserIdProvider);
    if (uid != null && _linkedReminderId != null) {
      await ref
          .read(remindersRepositoryProvider)
          .deleteReminder(uid, _linkedReminderId!);
    }
    await ref.read(habitsControllerProvider.notifier).deleteHabit(existing.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isMeasurable = _type == HabitType.measurable;
    final reminderLabel = _reminderTime.format(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit habit' : 'New habit'),
        actions: [
          if (_isEditing)
            IconButton(
              onPressed: _confirmDelete,
              tooltip: 'Delete habit',
              icon: Icon(
                Icons.delete_outline_rounded,
                color: AppColors.expense(context),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.space16),
        children: [
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 120,
            decoration: const InputDecoration(
              labelText: 'Habit name',
              hintText: 'Read books, Walk, Study',
            ),
          ),
          if (isMeasurable) ...[
            const SizedBox(height: AppConstants.space12),
            const SectionTitle(title: 'Target'),
            const SizedBox(height: AppConstants.space8),
            SegmentedTabs<TargetKind>(
              options: const [
                (value: TargetKind.atLeast, label: 'At least'),
                (value: TargetKind.atMost, label: 'At most'),
              ],
              selected: _targetKind,
              onChanged: (v) => setState(() => _targetKind = v),
            ),
            const SizedBox(height: AppConstants.space12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _targetController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Target value'),
                  ),
                ),
                const SizedBox(width: AppConstants.space12),
                Expanded(
                  child: TextField(
                    controller: _unitController,
                    maxLength: 40,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      hintText: 'pages, hour, km',
                      counterText: '',
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Frequency'),
          const SizedBox(height: AppConstants.space8),
          SegmentedTabs<_FreqMode>(
            options: const [
              (value: _FreqMode.daily, label: 'Every day'),
              (value: _FreqMode.weekdays, label: 'Weekdays'),
              (value: _FreqMode.timesPerWeek, label: 'Per week'),
            ],
            selected: _freqMode,
            onChanged: (mode) {
              setState(() {
                _freqMode = mode;
                if (mode == _FreqMode.daily) {
                  _days = {1, 2, 3, 4, 5, 6, 7};
                }
              });
              if (mode == _FreqMode.timesPerWeek) {
                _applyTimesPerWeek(_timesPerWeek);
              }
            },
          ),
          if (_freqMode == _FreqMode.timesPerWeek) ...[
            const SizedBox(height: AppConstants.space12),
            Row(
              children: [
                const Text('Times per week:'),
                const SizedBox(width: AppConstants.space12),
                IconButton(
                  onPressed: _timesPerWeek > 1
                      ? () => _applyTimesPerWeek(_timesPerWeek - 1)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                Text(
                  '$_timesPerWeek',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  onPressed: _timesPerWeek < 7
                      ? () => _applyTimesPerWeek(_timesPerWeek + 1)
                      : null,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
              ],
            ),
          ],
          if (_freqMode != _FreqMode.daily) ...[
            const SizedBox(height: AppConstants.space8),
            Wrap(
              spacing: AppConstants.space8,
              runSpacing: AppConstants.space8,
              children: _dayChips.map((chip) {
                final selected = _days.contains(chip.weekday);
                return FilterChip(
                  label: Text(chip.label),
                  selected: selected,
                  onSelected: (on) {
                    setState(() {
                      if (on) {
                        _days.add(chip.weekday);
                      } else {
                        _days.remove(chip.weekday);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Reminder'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Daily reminder'),
            subtitle: Text(_reminderEnabled ? 'At $reminderLabel' : 'Off'),
            value: _reminderEnabled,
            onChanged: (v) => setState(() => _reminderEnabled = v),
          ),
          if (_reminderEnabled)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: _reminderTime,
                  );
                  if (picked != null) {
                    setState(() => _reminderTime = picked);
                  }
                },
                icon: const Icon(Icons.schedule_rounded),
                label: Text('Time: $reminderLabel'),
              ),
            ),
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Color'),
          const SizedBox(height: AppConstants.space8),
          ColorPicker(
            selectedColorValue: _colorValue,
            onChanged: (v) => setState(() => _colorValue = v),
          ),
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Icon'),
          const SizedBox(height: AppConstants.space8),
          IconPicker(
            selectedIconCode: _iconCode,
            accentColor: Color(_colorValue),
            onChanged: (v) => setState(() => _iconCode = v),
          ),
          const SizedBox(height: AppConstants.space24),
          TextField(
            controller: _noteController,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              hintText: 'Why this habit matters or cue time',
            ),
          ),
          const SizedBox(height: AppConstants.space24),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.space16),
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving...' : 'Save habit'),
          ),
        ),
      ),
    );
  }
}
