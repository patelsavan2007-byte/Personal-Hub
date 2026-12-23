import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/constants/app_routes.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/formatters.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/confirm_dialog.dart';
import 'package:personal_hub/core/widgets/guest_upgrade_helper.dart';
import 'package:personal_hub/core/widgets/section_title.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/settings/data/models/user_settings.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final isGuest = ref.read(isGuestProvider);
    final ok = await showConfirmDialog(
      context,
      title: 'Delete account and data?',
      message: isGuest
          ? 'This permanently removes all guest data on this device.'
          : 'This asks you to confirm with Google, deletes all your Firestore data, and deletes your Firebase account.',
      confirmLabel: 'Delete permanently',
      destructive: true,
    );
    if (!ok) return;
    if (isGuest) {
      await ref.read(authControllerProvider.notifier).signOutGuestAndDeleteData();
    } else {
      await ref.read(authControllerProvider.notifier).deleteGoogleAccount();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final settings = ref.watch(userSettingsProvider);
    final isGuest = ref.watch(isGuestProvider);
    final accounts = (ref.watch(accountsStreamProvider).asData?.value ?? const [])
        .where((a) => !a.archived)
        .toList();

    final displayName = isGuest ? 'Guest' : (profile?.displayName ?? 'User');
    final email = isGuest ? 'Anonymous guest session' : (profile?.email ?? '');

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.space16),
        children: [
          const SectionTitle(title: 'Account'),
          const SizedBox(height: AppConstants.space8),
          AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.raised(context),
                  child: Text(
                    AppFormatters.initials(displayName),
                    style: TextStyle(
                      color: AppColors.accent(context),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppConstants.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(displayName,
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(email, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                if (isGuest)
                  TextButton(
                    onPressed: () => runGuestUpgradeFlow(context, ref),
                    child: const Text('Link Google'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Appearance'),
          const SizedBox(height: AppConstants.space8),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  title: const Text('Theme'),
                  trailing: DropdownButton<AppThemeSetting>(
                    value: settings.themeMode,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(
                        value: AppThemeSetting.dark,
                        child: Text('Dark'),
                      ),
                      DropdownMenuItem(
                        value: AppThemeSetting.light,
                        child: Text('Light'),
                      ),
                      DropdownMenuItem(
                        value: AppThemeSetting.system,
                        child: Text('System'),
                      ),
                    ],
                    onChanged: (mode) {
                      if (mode == null) return;
                      ref
                          .read(settingsControllerProvider.notifier)
                          .updateSettings(settings.copyWith(themeMode: mode));
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Currency'),
                  trailing: DropdownButton<String>(
                    value: AppConstants.currencySymbols
                            .containsKey(settings.currency)
                        ? settings.currency
                        : 'INR',
                    underline: const SizedBox.shrink(),
                    items: AppConstants.currencySymbols.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text('${e.key} (${e.value})'),
                          ),
                        )
                        .toList(),
                    onChanged: (code) {
                      if (code == null) return;
                      ref
                          .read(settingsControllerProvider.notifier)
                          .updateSettings(settings.copyWith(currency: code));
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Week starts on'),
                  trailing: DropdownButton<int>(
                    value: settings.weekStartsOn,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(
                        value: DateTime.monday,
                        child: Text('Monday'),
                      ),
                      DropdownMenuItem(
                        value: DateTime.sunday,
                        child: Text('Sunday'),
                      ),
                    ],
                    onChanged: (day) {
                      if (day == null) return;
                      ref
                          .read(settingsControllerProvider.notifier)
                          .updateSettings(settings.copyWith(weekStartsOn: day));
                    },
                  ),
                ),
                if (accounts.isNotEmpty) ...[
                  const Divider(height: 1),
                  ListTile(
                    title: const Text('Default account'),
                    trailing: DropdownButton<String>(
                      value: accounts.any((a) => a.id == settings.defaultAccountId)
                          ? settings.defaultAccountId
                          : accounts.first.id,
                      underline: const SizedBox.shrink(),
                      items: accounts
                          .map(
                            (a) => DropdownMenuItem(
                              value: a.id,
                              child: Text(a.name),
                            ),
                          )
                          .toList(),
                      onChanged: (id) {
                        if (id == null) return;
                        ref
                            .read(settingsControllerProvider.notifier)
                            .updateDefaultAccountId(id);
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Data and alerts'),
          const SizedBox(height: AppConstants.space8),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.import_export_rounded),
                  title: const Text('Import and export'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.importExport),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.health_and_safety_outlined),
                  title: const Text('Fix reminders'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.fixReminders),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('About'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.about),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.space24),
          OutlinedButton.icon(
            onPressed: () => runSignOutFlow(context, ref),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign out'),
          ),
          const SizedBox(height: AppConstants.space8),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.expense(context),
            ),
            onPressed: () => _confirmDeleteAccount(context, ref),
            icon: const Icon(Icons.delete_forever_outlined),
            label: const Text('Delete account and data'),
          ),
          const SizedBox(height: AppConstants.space24),
        ],
      ),
    );
  }
}
