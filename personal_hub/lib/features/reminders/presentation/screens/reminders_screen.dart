import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';
import 'package:personal_hub/core/widgets/error_view.dart';
import 'package:personal_hub/core/widgets/loading_view.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/core/widgets/section_header.dart';
import 'package:personal_hub/features/reminders/data/models/reminder.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:personal_hub/features/reminders/presentation/screens/reminder_form_screen.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

/// Reminders tab grouped into Today, Upcoming, and Past with enable toggles & undo delete.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remindersAsync = ref.watch(remindersStreamProvider);
    final isOffline = ref.watch(isOfflineOrPendingProvider);
    final now = DateTime.now();
    final todayKey = DateHelpers.toIsoDay(now);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        actions: [
          if (isOffline)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Center(child: OfflineChip()),
            ),
          IconButton(
            tooltip: 'Fix reminders',
            icon: const Icon(Icons.health_and_safety_outlined),
            onPressed: () => context.push('/fix-reminders'),
          ),
        ],
      ),
      body: remindersAsync.when(
        loading: () => const LoadingView(),
        error: (err, _) => ErrorView(
          message: FailureMapper.fromException(err).message,
          onRetry: () => ref.invalidate(remindersStreamProvider),
        ),
        data: (reminders) {
          if (reminders.isEmpty) {
            return EmptyState(
              icon: Icons.notifications_none_rounded,
              accentColor: AppColors.remindersTint,
              message: 'No reminders yet. Never miss anything important.',
              actionLabel: 'Add reminder',
              onAction: () => openReminderForm(context),
            );
          }

          final todayList = <Reminder>[];
          final upcomingList = <Reminder>[];
          final pastList = <Reminder>[];

          for (final r in reminders) {
            if (r.repeat == ReminderRepeat.daily) {
              todayList.add(r);
            } else if (!r.enabled || r.dateTime.isBefore(now)) {
              pastList.add(r);
            } else if (DateHelpers.toIsoDay(r.dateTime) == todayKey) {
              todayList.add(r);
            } else {
              upcomingList.add(r);
            }
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.space16,
              AppConstants.space8,
              AppConstants.space16,
              96,
            ),
            children: [
              if (todayList.isNotEmpty) ...[
                const SectionHeader(title: 'Today'),
                const SizedBox(height: AppConstants.space8),
                ...todayList.map((r) => _ReminderRow(reminder: r)),
                const SizedBox(height: AppConstants.space16),
              ],
              if (upcomingList.isNotEmpty) ...[
                const SectionHeader(title: 'Upcoming'),
                const SizedBox(height: AppConstants.space8),
                ...upcomingList.map((r) => _ReminderRow(reminder: r)),
                const SizedBox(height: AppConstants.space16),
              ],
              if (pastList.isNotEmpty) ...[
                const SectionHeader(title: 'Past'),
                const SizedBox(height: AppConstants.space8),
                ...pastList.map((r) => _ReminderRow(reminder: r)),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ReminderRow extends ConsumerWidget {
  const _ReminderRow({required this.reminder});

  final Reminder reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final timeStr = DateFormat('hh:mm a').format(reminder.dateTime);
    final dateStr = DateHelpers.formatShortDate(reminder.dateTime);
    final isAlarm = reminder.kind == ReminderKind.alarm;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.space8),
      child: Dismissible(
        key: ValueKey(reminder.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: AppConstants.space16),
          decoration: BoxDecoration(
            color: AppColors.expenseRed,
            borderRadius: BorderRadius.circular(AppConstants.cardRadius),
          ),
          child: const Icon(Icons.delete_rounded, color: Colors.white),
        ),
        onDismissed: (_) async {
          await ref
              .read(remindersControllerProvider.notifier)
              .deleteReminder(reminder.id);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Deleted "${reminder.title}"'),
              behavior: SnackBarBehavior.floating,
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () {
                  ref
                      .read(remindersControllerProvider.notifier)
                      .restoreReminder(reminder);
                },
              ),
            ),
          );
        },
        child: AppCard(
          onTap: () => openReminderForm(context, reminder: reminder),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.remindersTint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isAlarm ? Icons.alarm_rounded : Icons.notifications_rounded,
                  color: AppColors.remindersTint,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppConstants.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: reminder.enabled
                            ? null
                            : theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    Text(
                      reminder.repeat == ReminderRepeat.daily
                          ? '$timeStr • Daily'
                          : '$dateStr • $timeStr',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Switch(
                value: reminder.enabled,
                onChanged: (value) {
                  ref
                      .read(remindersControllerProvider.notifier)
                      .toggleEnabled(reminder, value);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
