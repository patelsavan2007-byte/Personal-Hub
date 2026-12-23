import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/app_logo_mark.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';

/// Entry screen with Google sign in and temporary guest mode.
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
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.space24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppLogoMark(
                    size: 36,
                    backgroundColor:
                        isDark ? AppColors.darkSurface : AppColors.lightText,
                    foregroundColor:
                        isDark ? AppColors.darkAccent : Colors.white,
                  ),
                  const SizedBox(width: AppConstants.space12),
                  Text(AppConstants.appName, style: theme.textTheme.titleLarge),
                ],
              ),
              const Spacer(),
              Text(
                'Habits, money, notes and reminders',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppConstants.space8),
              Text(
                'Sign in with Google to sync across phones, or use guest mode on this device only.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.secondaryText(context),
                ),
              ),
              if (failure != null) ...[
                const SizedBox(height: AppConstants.space16),
                AppCard(
                  borderColor: AppColors.expense(context),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.expense(context),
                      ),
                      const SizedBox(width: AppConstants.space12),
                      Expanded(
                        child: Text(
                          failure.message,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.expense(context),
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
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.login_rounded),
                  label: Text(
                    isLoading ? 'Signing in...' : 'Continue with Google',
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
                  icon: const Icon(Icons.person_outline_rounded),
                  label: const Text('Continue as guest'),
                ),
              ),
              const SizedBox(height: AppConstants.space8),
              Text(
                'Guest data is stored only on this phone and can be lost. Sign in with Google to keep it.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
