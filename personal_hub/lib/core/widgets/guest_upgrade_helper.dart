import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';

/// Shared helper to link a guest session to Google and handle existing-account conflicts.
Future<void> runGuestUpgradeFlow(BuildContext context, WidgetRef ref) async {
  final result = await ref.read(authControllerProvider.notifier).linkGuestWithGoogle();
  if (!context.mounted) return;

  switch (result) {
    case GuestLinkSucceeded():
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Signed in with Google. All your data is now saved permanently!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    case GuestLinkCancelled():
      break;
    case GuestLinkConflict(:final credential):
      final switchAccount = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Google account already has data'),
          content: const Text(
            'This Google account already has data. Sign in to it? The guest data on this phone will be discarded.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Stay as guest'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.expenseRed),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Switch account'),
            ),
          ],
        ),
      );
      if (switchAccount == true) {
        await ref
            .read(authControllerProvider.notifier)
            .switchGuestToGoogleCredential(credential);
      }
    case GuestLinkFailed(:final failure):
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failure.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

/// Shared sign-out flow: shows a destructive warning dialog for guests.
Future<void> runSignOutFlow(BuildContext context, WidgetRef ref) async {
  final isGuest = ref.read(isGuestProvider);
  if (!isGuest) {
    await ref.read(authControllerProvider.notifier).signOutGoogle();
    return;
  }

  final choice = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Sign out of guest mode?'),
      content: const Text(
        'Signing out will permanently delete your guest data. Sign in with Google first to keep it.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop('cancel'),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop('signout'),
          style: TextButton.styleFrom(foregroundColor: AppColors.expenseRed),
          child: const Text('Sign out anyway'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop('google'),
          child: const Text('Sign in with Google'),
        ),
      ],
    ),
  );

  if (!context.mounted) return;
  if (choice == 'google') {
    await runGuestUpgradeFlow(context, ref);
  } else if (choice == 'signout') {
    await ref.read(authControllerProvider.notifier).signOutGuestAndDeleteData();
  }
}

/// Small warning banner shown on Home when the user is in guest mode.
class GuestModeBanner extends ConsumerWidget {
  const GuestModeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(authControllerProvider).isLoading;

    return AppCard(
      backgroundColor: AppColors.warningAmber.withValues(alpha: 0.14),
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.space12,
        vertical: AppConstants.space8,
      ),
      onTap: isLoading ? null : () => runGuestUpgradeFlow(context, ref),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.warningAmber,
            size: 20,
          ),
          const SizedBox(width: AppConstants.space8),
          Expanded(
            child: Text(
              'Guest mode: data not saved permanently. Sign in with Google',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          const Icon(Icons.chevron_right_rounded, size: 20),
        ],
      ),
    );
  }
}
