import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/constants/app_routes.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/widgets/add_button.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';
import 'package:personal_hub/core/widgets/error_view.dart';
import 'package:personal_hub/core/widgets/loading_view.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/core/widgets/section_title.dart';
import 'package:personal_hub/features/reminders/data/models/reminder.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:personal_hub/features/reminders/presentation/screens/reminder_form_screen.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

/// Reminders list with large time on left, repeat info, kind icon, and enable toggle.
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
            onPressed: () => context.push(AppRoutes.fixReminders),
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
              message: 'No reminders scheduled.',
              actionLabel: 'Add reminder',
              onAction: () => openReminderForm(context),
            );
          }

          final todayList = <Reminder>[];
          final upcomingList = <Reminder>[];
          final pastList = <Reminder>[];

          for (final r in reminders) {
            if (r.repeat != ReminderRepeat.none) {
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
            children: [
              if (todayList.isNotEmpty) ...[
                const SectionTitle(title: 'Today and repeating'),
                const SizedBox(height: AppConstants.space8),
                for (final r in todayList) _ReminderRow(reminder: r),
                const SizedBox(height: AppConstants.space16),
              ],
              if (upcomingList.isNotEmpty) ...[
                const SectionTitle(title: 'Upcoming'),
                const SizedBox(height: AppConstants.space8),
                for (final r in upcomingList) _ReminderRow(reminder: r),
                const SizedBox(height: AppConstants.space16),
              ],
              if (pastList.isNotEmpty) ...[
                const SectionTitle(title: 'Past or disabled'),
                const SizedBox(height: AppConstants.space8),
                for (final r in pastList) _ReminderRow(reminder: r),
              ],
            ],
          );
        },
      ),
      floatingActionButton: AddButton(
        label: 'Add reminder',
        onPressed: () => openReminderForm(context),
      ),
    );
  }
}

class _ReminderRow extends ConsumerWidget {
  const _ReminderRow({required this.reminder});

  final Reminder reminder;

  String _repeatSummary() {
    switch (reminder.repeat) {
      case ReminderRepeat.none:
        return DateHelpers.formatShortDate(reminder.dateTime);
      case ReminderRepeat.daily:
        return 'Daily';
      case ReminderRepeat.weekly:
        const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        if (reminder.weekdays.isEmpty) return 'Weekly';
        return reminder.weekdays
            .where((d) => d >= 1 && d <= 7)
            .map((d) => labels[d - 1])
            .join(', ');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timeStr = DateFormat('h:mm').format(reminder.dateTime);
    final amPm = DateFormat('a').format(reminder.dateTime);
    final secondary = AppColors.secondaryText(context);
    final iconData = switch (reminder.kind) {
      ReminderKind.alarm => Icons.alarm_rounded,
      ReminderKind.ringtone => Icons.ring_volume_rounded,
      ReminderKind.notification => Icons.notifications_none_rounded,
    };

    return Dismissible(
      key: ValueKey(reminder.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppConstants.space16),
        color: AppColors.expense(context),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) async {
        await ref
            .read(remindersControllerProvider.notifier)
            .deleteReminder(reminder.id);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted "${reminder.title}"'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => ref
                  .read(remindersControllerProvider.notifier)
                  .restoreReminder(reminder),
            ),
          ),
        );
      },
      child: InkWell(
        onTap: () => openReminderForm(context, reminder: reminder),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.divider(context), width: 0.7),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 78,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      timeStr,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: reminder.enabled ? null : secondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    Text(amPm, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: reminder.enabled ? null : secondary,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(iconData, size: 13, color: secondary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${reminder.kind.label}, ${_repeatSummary()}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Switch(
                value: reminder.enabled,
                onChanged: (value) => ref
                    .read(remindersControllerProvider.notifier)
                    .toggleEnabled(reminder, value),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
