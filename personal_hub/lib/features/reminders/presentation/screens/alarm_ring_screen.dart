import 'package:alarm/alarm.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';

/// Full-screen alarm ringing UI shown over the lock screen when an alarm fires.
class AlarmRingScreen extends ConsumerStatefulWidget {
  const AlarmRingScreen({super.key, required this.alarmSettings});

  final AlarmSettings alarmSettings;

  @override
  ConsumerState<AlarmRingScreen> createState() => _AlarmRingScreenState();
}

class _AlarmRingScreenState extends ConsumerState<AlarmRingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 0.9,
      upperBound: 1.08,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nowText = DateFormat('hh:mm a').format(DateTime.now());
    final settings = widget.alarmSettings;
    final scheduler = ref.read(reminderSchedulerProvider);

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.space32),
          child: Column(
            children: [
              const Spacer(),
              ScaleTransition(
                scale: _pulse,
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppColors.remindersTint.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.alarm_rounded,
                    size: 48,
                    color: AppColors.remindersTint,
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.space24),
              Text(
                nowText,
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                      fontSize: 48,
                    ),
              ),
              const SizedBox(height: AppConstants.space12),
              Text(
                settings.notificationSettings.title,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                    ),
                textAlign: TextAlign.center,
              ),
              if (settings.notificationSettings.body.isNotEmpty) ...[
                const SizedBox(height: AppConstants.space8),
                Text(
                  settings.notificationSettings.body,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.darkTextSecondary,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _RoundAlarmButton(
                    icon: Icons.snooze_rounded,
                    label: 'Snooze 10m',
                    color: AppColors.warningAmber,
                    onTap: () async {
                      await scheduler.snoozeAlarm(settings);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
                  _RoundAlarmButton(
                    icon: Icons.alarm_off_rounded,
                    label: 'Dismiss',
                    color: AppColors.expenseRed,
                    onTap: () async {
                      await scheduler.dismissAlarm(settings.id);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.space24),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundAlarmButton extends StatelessWidget {
  const _RoundAlarmButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, size: 36, color: Colors.white),
          ),
        ),
        const SizedBox(height: AppConstants.space8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}
