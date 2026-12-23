import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/constants/app_routes.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/formatters.dart';
import 'package:personal_hub/core/widgets/amount_text.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/guest_upgrade_helper.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/core/widgets/section_title.dart';
import 'package:personal_hub/core/widgets/summary_row.dart';
import 'package:personal_hub/features/friends/presentation/providers/friends_providers.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';
import 'package:personal_hub/features/habits/domain/habit_stats.dart';
import 'package:personal_hub/features/habits/presentation/providers/habits_providers.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/money/presentation/screens/transaction_form_screen.dart';
import 'package:personal_hub/features/notes/presentation/providers/notes_providers.dart';
import 'package:personal_hub/features/notes/presentation/screens/note_editor_screen.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';

/// Flat solid-color Home dashboard connected to live Firestore providers.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final isGuest = ref.watch(isGuestProvider);
    final isOffline = ref.watch(isOfflineOrPendingProvider);
    final symbol = ref.watch(currencySymbolProvider);

    final totalBalance = ref.watch(currentBalancePaiseProvider);
    final monthSummary = ref.watch(currentMonthSummaryProvider);
    final habits = (ref.watch(habitsStreamProvider).asData?.value ?? const [])
        .where((h) => !h.archived)
        .toList();
    final logsByHabit = ref.watch(logsByHabitProvider);
    final habitCounts = ref.watch(todayHabitsSummaryProvider);
    final friendsTotals = ref.watch(friendsTotalsProvider);
    final upcomingReminders = ref.watch(upcomingRemindersProvider);
    final recentNotes = ref.watch(recentActiveNotesProvider);

    final now = DateTime.now();
    final today = DateHelpers.dateOnly(now);
    final todayKey = DateHelpers.toIsoDay(today);
    final scheduledToday = habits.where((h) => h.isScheduledOn(today)).toList();

    final greetingName = isGuest ? 'Guest' : (profile?.firstName ?? 'User');
    final displayName = isGuest ? 'Guest' : (profile?.displayName ?? 'User');

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${DateHelpers.greetingForHour(now.hour)}, $greetingName',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              DateHelpers.formatShortDate(now),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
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
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => context.push(AppRoutes.settings),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.raised(context),
                child: Text(
                  AppFormatters.initials(displayName),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent(context),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.space16),
        children: [
          if (isGuest) ...[
            const GuestModeBanner(),
            const SizedBox(height: AppConstants.space12),
          ],
          const SectionTitle(title: 'Balance'),
          const SizedBox(height: AppConstants.space8),
          AppCard(
            onTap: () => context.go(AppRoutes.money),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total across active accounts',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                AmountText(
                  paise: totalBalance,
                  currencySymbol: symbol,
                  tone: totalBalance < 0
                      ? AmountTone.expense
                      : AmountTone.neutral,
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: AppConstants.space12),
                SummaryRow(
                  bordered: false,
                  currencySymbol: symbol,
                  items: [
                    SummaryItem(
                      label: 'Expense',
                      paise: monthSummary.spentPaise,
                      tone: AmountTone.expense,
                      showSign: monthSummary.spentPaise > 0,
                    ),
                    SummaryItem(
                      label: 'Income',
                      paise: monthSummary.incomePaise,
                      tone: AmountTone.income,
                      showSign: monthSummary.incomePaise > 0,
                    ),
                    SummaryItem(
                      label: 'Net',
                      paise: monthSummary.netPaise,
                      tone: monthSummary.netPaise >= 0
                          ? AmountTone.income
                          : AmountTone.expense,
                      showSign: monthSummary.netPaise != 0,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.space16),
          Row(
            children: [
              Expanded(
                child: _QuickAddButton(
                  icon: Icons.add_card_outlined,
                  label: 'Expense',
                  onTap: () => openTransactionForm(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickAddButton(
                  icon: Icons.check_box_outlined,
                  label: 'Habit',
                  onTap: () => context.go(AppRoutes.habits),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickAddButton(
                  icon: Icons.people_outline_rounded,
                  label: 'Friend',
                  onTap: () => context.go(AppRoutes.friends),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickAddButton(
                  icon: Icons.note_add_outlined,
                  label: 'Note',
                  onTap: () => openNoteEditor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.space24),
          SectionTitle(
            title: "Today's habits (${habitCounts.done} of ${habitCounts.total})",
            actionLabel: 'All',
            onAction: () => context.go(AppRoutes.habits),
          ),
          const SizedBox(height: AppConstants.space8),
          AppCard(
            child: scheduledToday.isEmpty
                ? Text(
                    'No habits scheduled for today.',
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                : Column(
                    children: [
                      for (final h in scheduledToday.take(5))
                        _TodayHabitRow(
                          habit: h,
                          log: logsByHabit[h.id]?[todayKey],
                          onToggle: () async {
                            await ref
                                .read(habitsControllerProvider.notifier)
                                .toggleCell(
                                  h,
                                  today,
                                  logsByHabit[h.id]?[todayKey],
                                );
                            await HapticFeedback.lightImpact();
                          },
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: AppConstants.space24),
          SectionTitle(
            title: 'Friends',
            actionLabel: 'Open',
            onAction: () => context.go(AppRoutes.friends),
          ),
          const SizedBox(height: AppConstants.space8),
          SummaryRow(
            currencySymbol: symbol,
            items: [
              SummaryItem(
                label: 'You will get',
                paise: friendsTotals.youWillGetPaise,
                tone: AmountTone.income,
              ),
              SummaryItem(
                label: 'You will give',
                paise: friendsTotals.youWillGivePaise,
                tone: AmountTone.expense,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.space24),
          SectionTitle(
            title: 'Up next',
            actionLabel: 'All',
            onAction: () => context.push(AppRoutes.reminders),
          ),
          const SizedBox(height: AppConstants.space8),
          AppCard(
            child: upcomingReminders.isEmpty
                ? Text(
                    'No upcoming reminders.',
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                : Column(
                    children: [
                      for (final r in upcomingReminders)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            r.kind.name == 'alarm'
                                ? Icons.alarm_rounded
                                : Icons.notifications_none_rounded,
                            size: 18,
                          ),
                          title: Text(
                            r.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Text(
                            DateHelpers.formatEdited(r.dateTime),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          onTap: () => context.push(AppRoutes.reminders),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: AppConstants.space24),
          SectionTitle(
            title: 'Notes',
            actionLabel: 'View all',
            onAction: () => context.push(AppRoutes.notes),
          ),
          const SizedBox(height: AppConstants.space8),
          AppCard(
            child: recentNotes.isEmpty
                ? Text(
                    'No notes yet.',
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                : Column(
                    children: [
                      for (final n in recentNotes)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            n.pinned
                                ? Icons.push_pin_rounded
                                : Icons.notes_rounded,
                            size: 18,
                          ),
                          title: Text(
                            n.title.isEmpty ? 'Untitled' : n.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            n.previewText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => openNoteEditor(context, note: n),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: AppConstants.space24),
        ],
      ),
    );
  }
}

class _QuickAddButton extends StatelessWidget {
  const _QuickAddButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(AppConstants.cardRadius),
          border: Border.all(color: AppColors.divider(context)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: AppColors.accent(context)),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _TodayHabitRow extends StatelessWidget {
  const _TodayHabitRow({
    required this.habit,
    required this.log,
    required this.onToggle,
  });

  final Habit habit;
  final HabitLog? log;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final done = HabitStatsCalculator.isCompletedLog(habit, log);
    final color = Color(habit.colorValue);

    return InkWell(
      onTap: onToggle,
      child: SizedBox(
        height: AppConstants.minTapTarget,
        child: Row(
          children: [
            Icon(
              done ? Icons.check_rounded : Icons.close_rounded,
              color: done ? color : AppColors.secondaryText(context),
              size: 20,
            ),
            const SizedBox(width: AppConstants.space12),
            Expanded(
              child: Text(
                habit.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
