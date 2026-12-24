import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_routes.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/formatters.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/guest_upgrade_helper.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';
import 'package:personal_hub/features/habits/presentation/providers/habits_providers.dart';
import 'package:personal_hub/features/habits/presentation/screens/habit_form_screen.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/money/presentation/screens/transaction_form_screen.dart';
import 'package:personal_hub/features/notes/presentation/providers/notes_providers.dart';
import 'package:personal_hub/features/notes/presentation/screens/note_editor_screen.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:personal_hub/features/reminders/presentation/screens/reminder_form_screen.dart';
import 'package:personal_hub/features/settings/data/models/user_settings.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

import 'home_preferences.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final guest = ref.watch(isGuestProvider);
    final now = DateTime.now();
    final settings = profile?.settings ?? const UserSettings();
    final name = guest ? 'Guest' : profile?.firstName;
    final greeting = DateHelpers.greetingForHour(now.hour);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateHelpers.formatDayHeader(now),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              name == null ? greeting : '$greeting, $name',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Customize Home',
            icon: const Icon(Icons.tune_rounded),
            onPressed: profile == null
                ? null
                : () => customizeHome(context, ref),
          ),
          IconButton(
            tooltip: 'More',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => context.push(AppRoutes.more),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (ref.watch(isOfflineOrPendingProvider))
                const Align(
                  alignment: Alignment.centerLeft,
                  child: OfflineChip(),
                ),
              for (final section in settings.homeOrder)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _HomeCard(
                    section: section,
                    showDetails: profile != null && !settings.hideHomeDetails,
                  ),
                ),
              if (guest) const GuestModeBanner(),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeCard extends ConsumerWidget {
  const _HomeCard({required this.section, required this.showDetails});
  final HomeSection section;
  final bool showDetails;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (path, icon, color, action, add) = switch (section) {
      HomeSection.habits => (
        AppRoutes.habits,
        Icons.task_alt_rounded,
        AppColors.income(context),
        'Add habit',
        () => askHabitTypeAndOpenForm(context),
      ),
      HomeSection.money => (
        AppRoutes.money,
        Icons.account_balance_wallet_outlined,
        AppColors.accent(context),
        'Add transaction',
        () => openTransactionForm(context),
      ),
      HomeSection.notes => (
        AppRoutes.notes,
        Icons.sticky_note_2_outlined,
        AppColors.warning(context),
        'Add note',
        () => openNoteEditor(context),
      ),
      HomeSection.reminders => (
        AppRoutes.reminders,
        Icons.notifications_none_rounded,
        AppColors.expense(context),
        'Add reminder',
        () => openReminderForm(context),
      ),
    };
    final theme = Theme.of(context).textTheme;
    return AppCard(
      onTap: () => context.go(path),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withValues(alpha: .12),
                foregroundColor: color,
                child: Icon(icon, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(section.label, style: theme.titleMedium),
                    if (showDetails) ...[
                      const SizedBox(height: 3),
                      Text(
                        _summary(ref),
                        style: theme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: action,
                onPressed: add,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          if (showDetails && section == HomeSection.habits)
            const _HabitChecks(),
        ],
      ),
    );
  }

  String _summary(WidgetRef ref) {
    final sources = switch (section) {
      HomeSection.habits => [
        ref.watch(habitsStreamProvider),
        ref.watch(habitLogsStreamProvider),
      ],
      HomeSection.money => [
        ref.watch(accountsStreamProvider),
        ref.watch(transactionsStreamProvider),
      ],
      HomeSection.notes => [ref.watch(notesStreamProvider)],
      HomeSection.reminders => [ref.watch(remindersStreamProvider)],
    };
    if (sources.any((s) => s.hasError)) return 'Preview unavailable';
    if (sources.any((s) => !s.hasValue)) return 'Loading…';
    switch (section) {
      case HomeSection.habits:
        final counts = ref.watch(todayHabitsSummaryProvider);
        return counts.total == 0
            ? 'Nothing scheduled today'
            : '${counts.done} of ${counts.total} done today';
      case HomeSection.money:
        final balance = MoneyHelpers.formatPaise(
          ref.watch(currentBalancePaiseProvider),
          symbol: ref.watch(currencySymbolProvider),
        );
        return 'Balance  $balance';
      case HomeSection.notes:
        final note = ref.watch(recentActiveNotesProvider).firstOrNull;
        if (note == null) return 'No active notes';
        final title = note.title.trim().isEmpty ? 'Untitled' : note.title;
        return "${note.pinned ? 'Pinned' : 'Recent'} · $title";
      case HomeSection.reminders:
        final next = ref.watch(nextReminderProvider);
        return next == null
            ? 'Nothing coming up'
            : '${DateHelpers.formatEdited(next.next)} · ${next.reminder.title}';
    }
  }
}

class _HabitChecks extends ConsumerWidget {
  const _HabitChecks();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = DateHelpers.dateOnly(DateTime.now());
    final key = DateHelpers.toIsoDay(today);
    final habits = ref.watch(habitsStreamProvider).asData?.value ?? const [];
    if (ref.watch(habitLogsStreamProvider).asData == null) {
      return const SizedBox.shrink();
    }
    final logs = ref.watch(logsByHabitProvider);
    final quick = habits.where(
      (h) =>
          !h.archived &&
          h.type == HabitType.yesno &&
          h.isScheduledOn(today) &&
          logs[h.id]?[key]?.status != HabitLogStatus.skipped,
    );
    return Column(
      children: [
        for (final habit in quick.take(2))
          CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            activeColor: Color(habit.colorValue),
            title: Text(
              habit.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            value: logs[habit.id]?[key]?.status == HabitLogStatus.done,
            onChanged: (_) async {
              await ref
                  .read(habitsControllerProvider.notifier)
                  .toggleCell(habit, today, logs[habit.id]?[key]);
              await HapticFeedback.lightImpact();
            },
          ),
      ],
    );
  }
}
