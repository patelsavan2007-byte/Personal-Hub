import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/constants/app_routes.dart';
import 'package:personal_hub/core/theme/app_colors.dart';

/// More tab linking to Notes, Reminders, Import/Export, Settings, Legal, and About.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final divider = AppColors.divider(context);

    final items = [
      (icon: Icons.sticky_note_2_outlined, label: 'Notes', route: AppRoutes.notes),
      (icon: Icons.notifications_none_rounded, label: 'Reminders', route: AppRoutes.reminders),
      (icon: Icons.import_export_rounded, label: 'Import and export', route: AppRoutes.importExport),
      (icon: Icons.settings_outlined, label: 'Settings', route: AppRoutes.settings),
      (icon: Icons.privacy_tip_outlined, label: 'Privacy policy', route: AppRoutes.privacy),
      (icon: Icons.description_outlined, label: 'Terms and conditions', route: AppRoutes.terms),
      (icon: Icons.info_outline_rounded, label: 'About', route: AppRoutes.about),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: AppConstants.space8),
        itemCount: items.length,
        separatorBuilder: (_, _) => Divider(height: 1, color: divider),
        itemBuilder: (context, i) {
          final item = items[i];
          return ListTile(
            leading: Icon(item.icon),
            title: Text(item.label),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(item.route),
          );
        },
      ),
    );
  }
}
