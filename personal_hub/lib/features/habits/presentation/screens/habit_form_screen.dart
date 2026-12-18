import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/color_picker.dart';
import 'package:personal_hub/core/widgets/icon_picker.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';
import 'package:personal_hub/features/habits/presentation/providers/habits_providers.dart';

/// Opens the Add/Edit Habit full-screen form as a modal route.
Future<void> openHabitForm(BuildContext context, {Habit? habit}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => HabitFormScreen(existingHabit: habit),
    ),
  );
}

class HabitFormScreen extends ConsumerStatefulWidget {
  const HabitFormScreen({super.key, this.existingHabit});

  final Habit? existingHabit;

  @override
  ConsumerState<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends ConsumerState<HabitFormScreen> {
  final _nameController = TextEditingController();
  late int _iconCode;
  late int _colorValue;
  late Set<int> _days;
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
    _nameController.text = existing?.name ?? '';
    _iconCode = existing?.iconCode ?? Icons.water_drop_rounded.codePoint;
    _colorValue = existing?.colorValue ?? AppColors.habitsTint.toARGB32();
    _days = (existing?.days ?? const [1, 2, 3, 4, 5, 6, 7]).toSet();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a habit name.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_days.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one day of the week.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    final sortedDays = _days.toList()..sort();
    final habit = Habit(
      id: widget.existingHabit?.id ?? '',
      name: name,
      iconCode: _iconCode,
      colorValue: _colorValue,
      days: sortedDays,
    );

    final failure = await ref.read(habitsControllerProvider.notifier).saveHabit(habit);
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

  Future<void> _confirmDelete() async {
    final existing = widget.existingHabit;
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete habit?'),
        content: Text(
          'This removes "${existing.name}" and its entire completion history.',
        ),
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
    await ref.read(habitsControllerProvider.notifier).deleteHabit(existing.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEveryDay = _days.length == 7;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit habit' : 'Add habit'),
        actions: [
          if (_isEditing)
            IconButton(
              onPressed: _confirmDelete,
              tooltip: 'Delete habit',
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.expenseRed),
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
              hintText: 'e.g. Drink 8 glasses of water',
            ),
          ),
          const SizedBox(height: AppConstants.space16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Repeat days', style: theme.textTheme.titleMedium),
              TextButton(
                onPressed: () => setState(() => _days = {1, 2, 3, 4, 5, 6, 7}),
                child: Text(isEveryDay ? 'Every day ✓' : 'Every day'),
              ),
            ],
          ),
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
          const SizedBox(height: AppConstants.space24),
          Text('Color', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.space8),
          ColorPicker(
            selectedColorValue: _colorValue,
            onChanged: (v) => setState(() => _colorValue = v),
          ),
          const SizedBox(height: AppConstants.space24),
          Text('Icon', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.space8),
          IconPicker(
            selectedIconCode: _iconCode,
            accentColor: Color(_colorValue),
            onChanged: (v) => setState(() => _iconCode = v),
          ),
          const SizedBox(height: AppConstants.space32),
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
