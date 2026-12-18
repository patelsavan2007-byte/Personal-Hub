import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/formatters.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/error_view.dart';
import 'package:personal_hub/core/widgets/guest_upgrade_helper.dart';
import 'package:personal_hub/core/widgets/loading_view.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/core/widgets/section_header.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/settings/data/models/user_settings.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';
import 'package:share_plus/share_plus.dart';

/// Complete Settings screen: Profile, Guest upgrade, Starting balance, Theme,
/// Export JSON backup, Fix reminders, Sign out, and About.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _editStartingBalance(
    BuildContext context,
    WidgetRef ref,
    int currentPaise,
    String symbol,
  ) async {
    final rupees = currentPaise ~/ 100;
    final rem = currentPaise.abs() % 100;
    final controller = TextEditingController(
      text: rem == 0 ? '$rupees' : '$rupees.${rem.toString().padLeft(2, '0')}',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Starting balance'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: false,
          ),
          decoration: InputDecoration(
            labelText: 'Opening balance',
            prefixText: '$symbol ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved != true) return;
    final paise = MoneyHelpers.parseRupeesToPaise(controller.text);
    if (paise == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid amount.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    await ref
        .read(settingsControllerProvider.notifier)
        .updateOpeningBalancePaise(paise);
  }

  Future<void> _exportJsonBackup(BuildContext context, WidgetRef ref) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    final firestore = ref.read(firestoreProvider);

    try {
      final userRef = firestore.collection('users').doc(uid);
      final userSnap = await userRef.get();
      final export = <String, dynamic>{
        'exportedAt': DateTime.now().toIso8601String(),
        'user': _sanitizeForJson(userSnap.data() ?? {}),
      };

      const collections = [
        'categories',
        'habits',
        'habitLogs',
        'transactions',
        'friends',
        'friendEntries',
        'notes',
        'reminders',
      ];
      for (final name in collections) {
        final snap = await userRef.collection(name).get();
        export[name] = snap.docs
            .map((d) => {'id': d.id, ...(_sanitizeForJson(d.data()) as Map<String, dynamic>)})
            .toList();
      }

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}${Platform.pathSeparator}personal_hub_backup.json',
      );
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(export));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'Personal Hub data backup (JSON)',
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(FailureMapper.fromException(e).message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  dynamic _sanitizeForJson(dynamic value) {
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), _sanitizeForJson(v)));
    }
    if (value is List) {
      return value.map(_sanitizeForJson).toList();
    }
    if (value is DateTime) return value.toIso8601String();
    // Convert Firestore Timestamp or other objects via toDate/toString.
    try {
      final dynamic maybeDate = value.toDate();
      if (maybeDate is DateTime) return maybeDate.toIso8601String();
    } catch (_) {}
    if (value == null || value is String || value is num || value is bool) {
      return value;
    }
    return value.toString();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profileAsync = ref.watch(userProfileProvider);
    final isGuest = ref.watch(isGuestProvider);
    final isOffline = ref.watch(isOfflineOrPendingProvider);
    final authAction = ref.watch(authControllerProvider);
    final firebaseUser = ref.watch(authStateProvider).asData?.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          if (isOffline)
            const Padding(
              padding: EdgeInsets.only(right: AppConstants.space16),
              child: Center(child: OfflineChip()),
            ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const LoadingView(itemCount: 4),
        error: (err, _) => ErrorView(
          message: FailureMapper.fromException(err).message,
          onRetry: () => ref.invalidate(profileSnapshotProvider),
        ),
        data: (profile) {
          final settings = profile?.settings ?? const UserSettings();
          final openingPaise = profile?.openingBalancePaise ?? 0;
          final symbol = AppConstants.symbolForCurrency(settings.currency);
          final displayName = isGuest
              ? 'Guest'
              : ((profile?.displayName.isNotEmpty ?? false)
                  ? profile!.displayName
                  : (firebaseUser?.displayName ?? 'User'));
          final email = isGuest
              ? 'Temporary local account'
              : ((profile?.email.isNotEmpty ?? false)
                  ? profile!.email
                  : (firebaseUser?.email ?? ''));
          final photoUrl =
              isGuest ? null : (profile?.photoUrl ?? firebaseUser?.photoURL);

          return ListView(
            padding: const EdgeInsets.all(AppConstants.space16),
            children: [
              // Account section
              const SectionHeader(title: 'Account'),
              const SizedBox(height: AppConstants.space8),
              AppCard(
                child: Column(
                  children: [
                    Row(
                      children: [
                        _ProfileAvatar(name: displayName, photoUrl: photoUrl),
                        const SizedBox(width: AppConstants.space16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      displayName,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  if (isGuest) ...[
                                    const SizedBox(width: AppConstants.space8),
                                    Chip(
                                      label: const Text('Guest'),
                                      padding: EdgeInsets.zero,
                                      visualDensity: VisualDensity.compact,
                                      backgroundColor: AppColors.warningAmber
                                          .withValues(alpha: 0.16),
                                      side: BorderSide.none,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: AppConstants.space4),
                              Text(email, style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (isGuest) ...[
                      const SizedBox(height: AppConstants.space16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: authAction.isLoading
                              ? null
                              : () => runGuestUpgradeFlow(context, ref),
                          icon: const Icon(Icons.login_rounded),
                          label: const Text('Sign in with Google'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.space24),

              // Preferences section
              const SectionHeader(title: 'Preferences'),
              const SizedBox(height: AppConstants.space8),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.account_balance_wallet_outlined),
                      title: const Text('Starting balance'),
                      subtitle: Text(
                        MoneyHelpers.formatPaise(openingPaise, symbol: symbol),
                      ),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: () => _editStartingBalance(
                        context,
                        ref,
                        openingPaise,
                        symbol,
                      ),
                    ),
                    const Divider(),
                    const SizedBox(height: AppConstants.space12),
                    Text('Theme', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppConstants.space8),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<AppThemeSetting>(
                        segments: const [
                          ButtonSegment(
                            value: AppThemeSetting.system,
                            label: Text('System'),
                          ),
                          ButtonSegment(
                            value: AppThemeSetting.light,
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: AppThemeSetting.dark,
                            label: Text('Dark'),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (sel) {
                          ref
                              .read(settingsControllerProvider.notifier)
                              .updateSettings(
                                settings.copyWith(themeMode: sel.first),
                              );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.space24),

              // Tools & Data section
              const SectionHeader(title: 'Data & Reminders'),
              const SizedBox(height: AppConstants.space8),
              AppCard(
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.health_and_safety_outlined),
                      title: const Text('Fix reminders'),
                      subtitle: const Text('Permissions & battery tips'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/fix-reminders'),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.download_outlined),
                      title: const Text('Export my data'),
                      subtitle: const Text('Share a JSON backup file'),
                      trailing: const Icon(Icons.share_outlined),
                      onTap: () => _exportJsonBackup(context, ref),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.space24),

              // About section
              const SectionHeader(title: 'About'),
              const SizedBox(height: AppConstants.space8),
              const AppCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text(AppConstants.appName),
                  subtitle: Text('Version ${AppConstants.appVersion}'),
                ),
              ),
              const SizedBox(height: AppConstants.space24),

              // Sign out
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: authAction.isLoading
                      ? null
                      : () => runSignOutFlow(context, ref),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.expenseRed,
                    side: const BorderSide(color: AppColors.expenseRed),
                    minimumSize: const Size(
                      AppConstants.minTapTarget,
                      AppConstants.minTapTarget,
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Sign out'),
                ),
              ),
              const SizedBox(height: AppConstants.space32),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.name, this.photoUrl});

  final String name;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    if (photoUrl != null && photoUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 26,
        backgroundImage: NetworkImage(photoUrl!),
        onBackgroundImageError: (_, _) {},
      );
    }
    return CircleAvatar(
      radius: 26,
      backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
      child: Text(
        AppFormatters.initials(name),
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}
