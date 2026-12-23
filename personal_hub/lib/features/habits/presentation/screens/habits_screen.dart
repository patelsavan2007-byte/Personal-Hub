import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/constants/app_routes.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';
import 'package:personal_hub/core/widgets/error_view.dart';
import 'package:personal_hub/core/widgets/loading_view.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/habits/data/loop_habits_importer.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';
import 'package:personal_hub/features/habits/domain/habit_stats.dart';
import 'package:personal_hub/features/habits/presentation/providers/habits_providers.dart';
import 'package:personal_hub/features/habits/presentation/screens/habit_detail_screen.dart';
import 'package:personal_hub/features/habits/presentation/screens/habit_form_screen.dart';
import 'package:personal_hub/features/habits/presentation/widgets/habit_table_row.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

enum _HabitSort { manual, name, score }

/// Compact table-style Habits screen matching Design System V2.
class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  bool _showArchived = false;
  bool _hideCompletedToday = false;
  bool _show7Days = false;
  _HabitSort _sort = _HabitSort.manual;

  Future<void> _handleCellTap(
    Habit habit,
    DateTime date,
    HabitLog? current,
  ) async {
    if (habit.type == HabitType.yesno) {
      await ref.read(habitsControllerProvider.notifier).toggleCell(habit, date, current);
      await HapticFeedback.lightImpact();
      return;
    }

    final controller = TextEditingController(
      text: current?.value != null ? current!.value.toString() : '',
    );
    final result = await showDialog<double?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(habit.name),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: InputDecoration(
            labelText: habit.unit.isEmpty ? 'Value' : 'Value (${habit.unit})',
            hintText: 'Target: ${habit.targetValue}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(-1),
            child: const Text('Clear'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(controller.text.trim());
              if (parsed == null || parsed < 0) return;
              Navigator.of(ctx).pop(parsed);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    if (result < 0) {
      await ref
          .read(habitsControllerProvider.notifier)
          .setLog(habit, date, HabitLogStatus.missed, value: null);
    } else {
      final met = habit.meetsTarget(result);
      await ref.read(habitsControllerProvider.notifier).setLog(
            habit,
            date,
            met ? HabitLogStatus.done : HabitLogStatus.missed,
            value: result,
          );
    }
    await HapticFeedback.lightImpact();
  }

  Future<void> _confirmLoopImport() async {
    try {
      final result = await ref
          .read(loopHabitsImporterProvider)
          .importForUser(uid: ref.read(currentUserIdProvider)!, force: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Imported ${result.habitsImported} habits and ${result.logsImported} logs.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(FailureMapper.fromException(e).message)),
      );
    }
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.space16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Filter habits', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: AppConstants.space8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show archived habits'),
                  value: _showArchived,
                  onChanged: (v) {
                    setSheetState(() => _showArchived = v);
                    setState(() => _showArchived = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hide completed today'),
                  value: _hideCompletedToday,
                  onChanged: (v) {
                    setSheetState(() => _hideCompletedToday = v);
                    setState(() => _hideCompletedToday = v);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).asData?.value;
    final isOwnerEmail =
        user?.email?.toLowerCase() == LoopHabitsImporter.targetOwnerEmail;
    ref.watch(loopHabitsAutoImportProvider);
    final habitsAsync = ref.watch(habitsStreamProvider);
    final logsByHabit = ref.watch(logsByHabitProvider);
    final isOffline = ref.watch(isOfflineOrPendingProvider);

    final today = DateHelpers.dateOnly(DateTime.now());
    final dayCount = _show7Days ? 7 : 5;
    final cellWidth = _show7Days ? 38.0 : 48.0;
    final daysNewestFirst = List.generate(
      dayCount,
      (i) => DateTime(today.year, today.month, today.day - i),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Habits'),
        actions: [
          if (isOffline)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Center(child: OfflineChip()),
            ),
          IconButton(
            tooltip: 'Reminders',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () => context.push(AppRoutes.reminders),
          ),
          IconButton(
            tooltip: 'Add habit',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => askHabitTypeAndOpenForm(context),
          ),
          IconButton(
            tooltip: 'Filter',
            icon: const Icon(Icons.filter_list_rounded),
            onPressed: _openFilterSheet,
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'days5') setState(() => _show7Days = false);
              if (v == 'days7') setState(() => _show7Days = true);
              if (v == 'sort_manual') setState(() => _sort = _HabitSort.manual);
              if (v == 'sort_name') setState(() => _sort = _HabitSort.name);
              if (v == 'sort_score') setState(() => _sort = _HabitSort.score);
              if (v == 'import_loop') _confirmLoopImport();
            },
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                value: 'days5',
                checked: !_show7Days,
                child: const Text('Show 5 days'),
              ),
              CheckedPopupMenuItem(
                value: 'days7',
                checked: _show7Days,
                child: const Text('Show 7 days'),
              ),
              const PopupMenuDivider(),
              CheckedPopupMenuItem(
                value: 'sort_manual',
                checked: _sort == _HabitSort.manual,
                child: const Text('Sort: Manual order'),
              ),
              CheckedPopupMenuItem(
                value: 'sort_name',
                checked: _sort == _HabitSort.name,
                child: const Text('Sort: Name'),
              ),
              CheckedPopupMenuItem(
                value: 'sort_score',
                checked: _sort == _HabitSort.score,
                child: const Text('Sort: Score'),
              ),
              if (isOwnerEmail) ...[
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'import_loop',
                  child: Text('Re-import Loop Habits CSV'),
                ),
              ],
            ],
          ),
        ],
      ),
      body: habitsAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          message: FailureMapper.fromException(e).message,
          onRetry: () => ref.invalidate(habitsStreamProvider),
        ),
        data: (allHabits) {
          final todayKey = DateHelpers.toIsoDay(today);
          final list = allHabits.where((h) {
            if (!_showArchived && h.archived) return false;
            if (_hideCompletedToday &&
                HabitStatsCalculator.isCompletedLog(h, logsByHabit[h.id]?[todayKey])) {
              return false;
            }
            return true;
          }).toList();

          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.check_box_outlined,
              message: allHabits.isEmpty
                  ? 'No habits yet. Add one to start tracking daily.'
                  : 'No habits match the current filter.',
              actionLabel: allHabits.isEmpty ? 'Add habit' : null,
              onAction: allHabits.isEmpty
                  ? () => askHabitTypeAndOpenForm(context)
                  : null,
            );
          }

          final scores = <String, int>{
            for (final h in list)
              h.id: HabitStatsCalculator.computeScore(
                habit: h,
                logsByDateKey: logsByHabit[h.id] ?? const {},
                asOf: today,
              ),
          };

          if (_sort == _HabitSort.name) {
            list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
          } else if (_sort == _HabitSort.score) {
            list.sort((a, b) => (scores[b.id] ?? 0).compareTo(scores[a.id] ?? 0));
          }

          final canReorder =
              _sort == _HabitSort.manual && !_showArchived && !_hideCompletedToday;

          return Column(
            children: [
              _DaysHeaderRow(daysNewestFirst: daysNewestFirst, cellWidth: cellWidth),
              Expanded(
                child: canReorder
                    ? ReorderableListView.builder(
                        buildDefaultDragHandles: true,
                        itemCount: list.length,
                        onReorderItem: (oldIndex, newIndex) {
                          final updated = List<Habit>.from(list);
                          final moved = updated.removeAt(oldIndex);
                          updated.insert(newIndex, moved);
                          ref.read(habitsControllerProvider.notifier).reorder(updated);
                        },
                        itemBuilder: (context, index) {
                          final h = list[index];
                          return HabitTableRow(
                            key: ValueKey(h.id),
                            habit: h,
                            score: scores[h.id] ?? 0,
                            daysNewestFirst: daysNewestFirst,
                            logsByDateKey: logsByHabit[h.id] ?? const {},
                            cellWidth: cellWidth,
                            onOpenDetail: () => openHabitDetail(context, h),
                            onTapCell: (d, log) => _handleCellTap(h, d, log),
                            onLongPressCell: (d, log) async {
                              await ref
                                  .read(habitsControllerProvider.notifier)
                                  .toggleSkip(h, d, log);
                              await HapticFeedback.selectionClick();
                            },
                          );
                        },
                      )
                    : ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (context, index) {
                          final h = list[index];
                          return HabitTableRow(
                            key: ValueKey(h.id),
                            habit: h,
                            score: scores[h.id] ?? 0,
                            daysNewestFirst: daysNewestFirst,
                            logsByDateKey: logsByHabit[h.id] ?? const {},
                            cellWidth: cellWidth,
                            onOpenDetail: () => openHabitDetail(context, h),
                            onTapCell: (d, log) => _handleCellTap(h, d, log),
                            onLongPressCell: (d, log) async {
                              await ref
                                  .read(habitsControllerProvider.notifier)
                                  .toggleSkip(h, d, log);
                              await HapticFeedback.selectionClick();
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DaysHeaderRow extends StatelessWidget {
  const _DaysHeaderRow({
    required this.daysNewestFirst,
    required this.cellWidth,
  });

  final List<DateTime> daysNewestFirst;
  final double cellWidth;

  @override
  Widget build(BuildContext context) {
    final divider = AppColors.divider(context);
    final secondary = AppColors.secondaryText(context);
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.raised(context),
        border: Border(
          top: BorderSide(color: divider),
          bottom: BorderSide(color: divider),
        ),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: AppConstants.space12),
              child: Text('HABIT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            ),
          ),
          for (final d in daysNewestFirst)
            SizedBox(
              width: cellWidth,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateHelpers.weekdayShortUpper(d),
                    style: TextStyle(fontSize: 9, color: secondary, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${d.day}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: d == DateHelpers.dateOnly(DateTime.now())
                          ? AppColors.accent(context)
                          : null,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
