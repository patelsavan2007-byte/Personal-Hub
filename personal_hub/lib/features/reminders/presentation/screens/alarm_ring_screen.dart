import 'package:alarm/alarm.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';

/// Flat dark full-screen alarm screen without decorative looping animation.
class AlarmRingScreen extends ConsumerWidget {
  const AlarmRingScreen({super.key, required this.alarmSettings});

  final AlarmSettings alarmSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nowText = DateFormat('h:mm a').format(DateTime.now());
    final scheduler = ref.read(reminderSchedulerProvider);

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.space24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.darkRaised,
                  borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                  border: Border.all(color: AppColors.darkDivider),
                ),
                child: const Icon(
                  Icons.alarm_rounded,
                  size: 36,
                  color: AppColors.darkExpense,
                ),
              ),
              const SizedBox(height: AppConstants.space24),
              Text(
                nowText,
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: AppColors.darkText,
                      fontSize: 44,
                    ),
              ),
              const SizedBox(height: AppConstants.space12),
              Text(
                alarmSettings.notificationSettings.title,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.darkText,
                    ),
                textAlign: TextAlign.center,
              ),
              if (alarmSettings.notificationSettings.body.isNotEmpty) ...[
                const SizedBox(height: AppConstants.space8),
                Text(
                  alarmSettings.notificationSettings.body,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.darkTextSecondary,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.darkWarning,
                        side: const BorderSide(color: AppColors.darkWarning),
                        minimumSize: const Size(0, 56),
                      ),
                      onPressed: () async {
                        await scheduler.snoozeAlarm(alarmSettings);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.snooze_rounded),
                      label: const Text('Snooze 10m'),
                    ),
                  ),
                  const SizedBox(width: AppConstants.space12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.darkExpense,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 56),
                      ),
                      onPressed: () async {
                        await scheduler.dismissAlarm(alarmSettings.id);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.alarm_off_rounded),
                      label: const Text('Dismiss'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
