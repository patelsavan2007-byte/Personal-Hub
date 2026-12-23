import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/confirm_dialog.dart';
import 'package:personal_hub/core/widgets/score_ring.dart';
import 'package:personal_hub/core/widgets/section_title.dart';
import 'package:personal_hub/core/widgets/segmented_tabs.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';
import 'package:personal_hub/features/habits/domain/habit_stats.dart';
import 'package:personal_hub/features/habits/domain/habit_streak.dart';
import 'package:personal_hub/features/habits/presentation/providers/habits_providers.dart';
import 'package:personal_hub/features/habits/presentation/screens/habit_form_screen.dart';
import 'package:personal_hub/features/habits/presentation/widgets/habit_detail_charts.dart';

Future<void> openHabitDetail(BuildContext context, Habit habit) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => HabitDetailScreen(habitId: habit.id),
    ),
  );
}

class HabitDetailScreen extends ConsumerStatefulWidget {
  const HabitDetailScreen({super.key, required this.habitId});

  final String habitId;

  @override
  ConsumerState<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends ConsumerState<HabitDetailScreen> {
  String _scorePeriod = 'month';
  String _historyPeriod = 'month';

  String _signedPercent(int delta) {
    if (delta > 0) return '+$delta%';
    return '$delta%';
  }

  @override
  Widget build(BuildContext context) {
    final habits = ref.watch(habitsStreamProvider).asData?.value ?? const [];
    final habit = habits.where((h) => h.id == widget.habitId).firstOrNull;
    if (habit == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Habit')),
        body: const Center(child: Text('Habit not found.')),
      );
    }

    final logsMap = ref.watch(logsByHabitProvider)[habit.id] ?? const {};
    final today = DateTime.now();
    final color = Color(habit.colorValue);
    final overview = HabitStatsCalculator.computeOverview(
      habit: habit,
      logsByDateKey: logsMap,
      today: today,
    );

    final doneKeys = <String>{};
    final skippedKeys = <String>{};
    for (final entry in logsMap.entries) {
      if (entry.value.status == HabitLogStatus.skipped) {
        skippedKeys.add(entry.key);
      } else if (HabitStatsCalculator.isCompletedLog(habit, entry.value)) {
        doneKeys.add(entry.key);
      }
    }

    final runs = HabitStreakCalculator.bestStreaks(
      scheduledDays: habit.days,
      doneDateKeys: doneKeys,
      skippedDateKeys: skippedKeys,
      limit: 10,
    );
    final scorePoints = HabitStatsCalculator.scoreSeries(
      habit: habit,
      logsByDateKey: logsMap,
      today: today,
      period: _scorePeriod,
    );
    final historyPoints = HabitStatsCalculator.historyBars(
      habit: habit,
      logsByDateKey: logsMap,
      today: today,
      period: _historyPeriod,
    );
    final matrix = HabitStatsCalculator.frequencyMatrix(
      habit: habit,
      logsByDateKey: logsMap,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(habit.name),
        actions: [
          IconButton(
            tooltip: 'Edit habit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => openHabitForm(context, habit: habit),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'archive') {
                await ref
                    .read(habitsControllerProvider.notifier)
                    .setArchived(habit.id, !habit.archived);
              } else if (value == 'delete') {
                final ok = await showConfirmDialog(
                  context,
                  title: 'Delete habit?',
                  message: 'Removes "${habit.name}" and all completion logs.',
                  confirmLabel: 'Delete',
                  destructive: true,
                );
                if (!ok) return;
                await ref
                    .read(habitsControllerProvider.notifier)
                    .deleteHabit(habit.id);
                if (context.mounted) Navigator.of(context).pop();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'archive',
                child: Text(habit.archived ? 'Unarchive' : 'Archive'),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Text('Delete'),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.space16),
        children: [
          const SectionTitle(title: 'Overview'),
          const SizedBox(height: AppConstants.space8),
          AppCard(
            child: Row(
              children: [
                ScoreRing(
                  percent: overview.score,
                  color: color,
                  size: 68,
                  strokeWidth: 6,
                  showLabel: true,
                ),
                const SizedBox(width: AppConstants.space16),
                Expanded(
                  child: Wrap(
                    spacing: AppConstants.space16,
                    runSpacing: AppConstants.space8,
                    children: [
                      _StatChip(
                        label: 'Month',
                        value: _signedPercent(overview.monthChange),
                        color: overview.monthChange >= 0
                            ? AppColors.income(context)
                            : AppColors.expense(context),
                      ),
                      _StatChip(
                        label: 'Year',
                        value: _signedPercent(overview.yearChange),
                        color: overview.yearChange >= 0
                            ? AppColors.income(context)
                            : AppColors.expense(context),
                      ),
                      _StatChip(
                        label: 'Total',
                        value: '${overview.totalCompletions}',
                      ),
                      _StatChip(
                        label: 'Streak',
                        value: '${overview.currentStreak}d',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (habit.note.isNotEmpty) ...[
            const SizedBox(height: AppConstants.space8),
            Text(habit.note, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Score'),
          const SizedBox(height: AppConstants.space8),
          AppCard(
            child: Column(
              children: [
                SegmentedTabs<String>(
                  options: const [
                    (value: 'week', label: 'Week'),
                    (value: 'month', label: 'Month'),
                    (value: 'year', label: 'Year'),
                  ],
                  selected: _scorePeriod,
                  onChanged: (v) => setState(() => _scorePeriod = v),
                ),
                const SizedBox(height: AppConstants.space16),
                HabitScoreLineChart(points: scorePoints, color: color),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'History'),
          const SizedBox(height: AppConstants.space8),
          AppCard(
            child: Column(
              children: [
                SegmentedTabs<String>(
                  options: const [
                    (value: 'week', label: 'Week'),
                    (value: 'month', label: 'Month'),
                    (value: 'year', label: 'Year'),
                  ],
                  selected: _historyPeriod,
                  onChanged: (v) => setState(() => _historyPeriod = v),
                ),
                const SizedBox(height: AppConstants.space16),
                HabitHistoryBarChart(points: historyPoints, color: color),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Calendar'),
          const SizedBox(height: AppConstants.space8),
          AppCard(
            child: HabitCalendarGrid(
              habit: habit,
              logsByDateKey: logsMap,
              today: today,
              color: color,
            ),
          ),
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Best streaks'),
          const SizedBox(height: AppConstants.space8),
          AppCard(child: BestStreaksList(runs: runs, color: color)),
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Frequency'),
          const SizedBox(height: AppConstants.space8),
          AppCard(child: HabitFrequencyDotMatrix(matrix: matrix, color: color)),
          const SizedBox(height: AppConstants.space24),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 78,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}
