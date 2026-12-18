import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';

/// Clean entry screen offering Google Sign-In or temporary Guest mode.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authAction = ref.watch(authControllerProvider);
    final isLoading = authAction.isLoading;
    final failure = authAction.error is AppFailure
        ? authAction.error! as AppFailure
        : null;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.space24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.hub_rounded,
                  size: 42,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppConstants.space24),
              Text(
                'Your life, in one place',
                style: theme.textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppConstants.space8),
              Text(
                'Habits, money, friends, notes, and reminders — simple, calm, and offline-ready.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.textTheme.bodySmall?.color,
                ),
                textAlign: TextAlign.center,
              ),
              if (failure != null) ...[
                const SizedBox(height: AppConstants.space24),
                AppCard(
                  backgroundColor: AppColors.expenseRed.withValues(alpha: 0.08),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.expenseRed,
                      ),
                      const SizedBox(width: AppConstants.space12),
                      Expanded(
                        child: Text(
                          failure.message,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.expenseRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isLoading
                      ? null
                      : () => ref
                          .read(authControllerProvider.notifier)
                          .signInWithGoogle(),
                  icon: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.login_rounded),
                  label: Text(
                    isLoading ? 'Please wait...' : 'Continue with Google',
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.space12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () => ref
                          .read(authControllerProvider.notifier)
                          .signInAsGuest(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(
                      AppConstants.minTapTarget,
                      AppConstants.minTapTarget,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppConstants.inputRadius),
                    ),
                  ),
                  icon: const Icon(Icons.person_outline_rounded),
                  label: const Text('Continue as guest'),
                ),
              ),
              const SizedBox(height: AppConstants.space8),
              Text(
                'Guest data is saved only on this phone and can be lost. Sign in with Google to keep it forever.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
