import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/section_title.dart';

/// Guides the user to allow every Android permission required for reliable reminders.
class FixRemindersScreen extends StatefulWidget {
  const FixRemindersScreen({super.key});

  @override
  State<FixRemindersScreen> createState() => _FixRemindersScreenState();
}

class _FixRemindersScreenState extends State<FixRemindersScreen>
    with WidgetsBindingObserver {
  bool _notificationsGranted = false;
  bool _exactAlarmGranted = false;
  bool _batteryUnrestricted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStatuses();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkStatuses();
    }
  }

  Future<void> _checkStatuses() async {
    final notif = await Permission.notification.isGranted;
    final exact = await Permission.scheduleExactAlarm.isGranted;
    final battery = await Permission.ignoreBatteryOptimizations.isGranted;
    if (!mounted) return;
    setState(() {
      _notificationsGranted = notif;
      _exactAlarmGranted = exact;
      _batteryUnrestricted = battery;
    });
  }

  Future<void> _request(Permission permission) async {
    final status = await permission.request();
    if (status.isPermanentlyDenied) {
      await openAppSettings();
    }
    await _checkStatuses();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fix reminders')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.space16),
        children: [
          Text(
            'Android can delay reminders or stop alarms to save battery. Enable each setting below.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.secondaryText(context),
                ),
          ),
          const SizedBox(height: AppConstants.space16),
          _PermissionCard(
            title: 'Notifications (Android 13+)',
            subtitle: 'Allows Personal Hub to show reminder alerts.',
            granted: _notificationsGranted,
            onFix: () => _request(Permission.notification),
          ),
          const SizedBox(height: AppConstants.space8),
          _PermissionCard(
            title: 'Exact alarms',
            subtitle: 'Fires reminders and alarms on the exact minute.',
            granted: _exactAlarmGranted,
            onFix: () => _request(Permission.scheduleExactAlarm),
          ),
          const SizedBox(height: AppConstants.space8),
          _PermissionCard(
            title: 'Unrestricted battery',
            subtitle: 'Prevents the phone from stopping alarms while locked.',
            granted: _batteryUnrestricted,
            onFix: () => _request(Permission.ignoreBatteryOptimizations),
          ),
          const SizedBox(height: AppConstants.space12),
          OutlinedButton.icon(
            onPressed: openAppSettings,
            icon: const Icon(Icons.settings_outlined),
            label: const Text('Open app system settings'),
          ),
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Brand-specific steps'),
          const SizedBox(height: AppConstants.space8),
          const AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _BrandTip(
                  brand: 'Xiaomi, Redmi, POCO',
                  tip: 'App Info -> Autostart ON, Battery saver -> No restrictions.',
                ),
                Divider(height: 20),
                _BrandTip(
                  brand: 'Oppo, Realme, OnePlus',
                  tip: 'App Info -> Battery usage -> Allow background activity and Auto-launch.',
                ),
                Divider(height: 20),
                _BrandTip(
                  brand: 'Vivo, iQOO',
                  tip: 'Battery -> High background power consumption -> Turn ON for Personal Hub.',
                ),
                Divider(height: 20),
                _BrandTip(
                  brand: 'Samsung',
                  tip: 'App Info -> Battery -> Unrestricted. Remove from Sleeping apps.',
                ),
                Divider(height: 20),
                _BrandTip(
                  brand: 'Motorola',
                  tip: 'App Info -> App battery usage -> Unrestricted.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onFix,
  });

  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final color = granted ? AppColors.income(context) : AppColors.expense(context);
    return AppCard(
      child: Row(
        children: [
          Icon(
            granted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            color: color,
            size: 24,
          ),
          const SizedBox(width: AppConstants.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          if (!granted)
            TextButton(onPressed: onFix, child: const Text('Allow'))
          else
            Text(
              'ON',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
            ),
        ],
      ),
    );
  }
}

class _BrandTip extends StatelessWidget {
  const _BrandTip({required this.brand, required this.tip});

  final String brand;
  final String tip;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(brand, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(tip, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
