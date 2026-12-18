import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/utils/icon_registry.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';
import 'package:personal_hub/core/widgets/error_view.dart';
import 'package:personal_hub/core/widgets/loading_view.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';
import 'package:personal_hub/features/habits/domain/habit_streak.dart';
import 'package:personal_hub/features/habits/presentation/providers/habits_providers.dart';
import 'package:personal_hub/features/habits/presentation/screens/habit_form_screen.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

/// Habits screen showing today's habits, streaks, 7-day strip, and quick check buttons.
class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(habitsStreamProvider);
    final doneMap = ref.watch(doneDatesByHabitProvider);
    final isOffline = ref.watch(isOfflineOrPendingProvider);
    final today = DateTime.now();
    final todayKey = DateHelpers.toIsoDay(today);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Habits'),
        actions: [
          if (isOffline)
            const Padding(
              padding: EdgeInsets.only(right: AppConstants.space16),
              child: Center(child: OfflineChip()),
            ),
        ],
      ),
      body: habitsAsync.when(
        loading: () => const LoadingView(),
        error: (err, _) => ErrorView(
          message: FailureMapper.fromException(err).message,
          onRetry: () => ref.invalidate(habitsStreamProvider),
        ),
        data: (habits) {
          if (habits.isEmpty) {
            return EmptyState(
              icon: Icons.check_circle_outline_rounded,
              accentColor: AppColors.habitsTint,
              message: 'No habits yet. Start with one small habit.',
              actionLabel: 'Add habit',
              onAction: () => openHabitForm(context),
            );
          }

          final scheduledToday = habits.where((h) => h.isScheduledOn(today)).toList();
          final otherHabits = habits.where((h) => !h.isScheduledOn(today)).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.space16,
              AppConstants.space8,
              AppConstants.space16,
              96,
            ),
            children: [
              if (scheduledToday.isNotEmpty) ...[
                Text(
                  'Today (${DateHelpers.formatShortDate(today)})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppConstants.space8),
                ...scheduledToday.map((habit) {
                  final doneSet = doneMap[habit.id] ?? const <String>{};
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppConstants.space12),
                    child: _HabitCard(
                      habit: habit,
                      doneKeys: doneSet,
                      isDoneToday: doneSet.contains(todayKey),
                      streak: computeHabitStreak(habit, doneMap),
                      today: today,
                      onToggle: () async {
                        await HapticFeedback.lightImpact();
                        await ref
                            .read(habitsControllerProvider.notifier)
                            .toggleToday(habit, doneSet.contains(todayKey));
                      },
                      onTap: () => openHabitForm(context, habit: habit),
                    ),
                  );
                }),
              ],
              if (otherHabits.isNotEmpty) ...[
                const SizedBox(height: AppConstants.space8),
                Text(
                  'Rest day',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppConstants.space8),
                ...otherHabits.map((habit) {
                  final doneSet = doneMap[habit.id] ?? const <String>{};
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppConstants.space12),
                    child: _HabitCard(
                      habit: habit,
                      doneKeys: doneSet,
                      isDoneToday: doneSet.contains(todayKey),
                      streak: computeHabitStreak(habit, doneMap),
                      today: today,
                      onToggle: () async {
                        await HapticFeedback.lightImpact();
                        await ref
                            .read(habitsControllerProvider.notifier)
                            .toggleToday(habit, doneSet.contains(todayKey));
                      },
                      onTap: () => openHabitForm(context, habit: habit),
                    ),
                  );
                }),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.doneKeys,
    required this.isDoneToday,
    required this.streak,
    required this.today,
    required this.onToggle,
    required this.onTap,
  });

  final Habit habit;
  final Set<String> doneKeys;
  final bool isDoneToday;
  final int streak;
  final DateTime today;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(habit.colorValue);
    final week = HabitStreakCalculator.last7Days(today);

    return AppCard(
      onTap: onTap,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  IconRegistry.fromCodePoint(
                    habit.iconCode,
                    fallback: Icons.check_circle_rounded,
                  ),
                  color: color,
                ),
              ),
              const SizedBox(width: AppConstants.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        decoration: isDoneToday ? TextDecoration.lineThrough : null,
                        color: isDoneToday ? theme.textTheme.bodySmall?.color : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          size: 16,
                          color: AppColors.friendsTint,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '$streak day streak',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                checked: isDoneToday,
                label: isDoneToday ? 'Mark ${habit.name} undone' : 'Mark ${habit.name} done',
                child: InkWell(
                  onTap: onToggle,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: AppConstants.minTapTarget,
                    height: AppConstants.minTapTarget,
                    child: Center(
                      child: AnimatedContainer(
                        duration: AppConstants.animDuration,
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isDoneToday ? color : Colors.transparent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDoneToday ? color : theme.dividerColor,
                            width: 2,
                          ),
                        ),
                        child: isDoneToday
                            ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.space12),
          // Simple 7-day strip (oldest on left, today on right)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: week.map((d) {
              final key = DateHelpers.toIsoDay(d);
              final done = doneKeys.contains(key);
              final scheduled = habit.isScheduledOn(d);
              final isToday = key == DateHelpers.toIsoDay(today);
              final label = const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][d.weekday - 1];

              return Column(
                children: [
                  Text(label, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: done
                          ? color
                          : scheduled
                              ? theme.dividerColor.withValues(alpha: 0.35)
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: isToday
                          ? Border.all(color: color, width: 1.8)
                          : null,
                    ),
                    child: done
                        ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                        : null,
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
