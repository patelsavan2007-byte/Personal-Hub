import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/theme/theme_provider.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/big_amount_text.dart';
import 'package:personal_hub/core/widgets/section_header.dart';

/// Phase 1 Home Dashboard shell. Connected to live module data in Phase 8.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.space16),
          children: [
            // 1. Greeting row + avatar / quick theme switcher for Phase 1 testing
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${DateHelpers.greetingForHour(now.hour)}, Savan',
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppConstants.space4),
                      Text(
                        DateHelpers.formatShortDate(now),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Switch theme (${themeMode.name})',
                  onPressed: () =>
                      ref.read(themeModeProvider.notifier).cycleThemeMode(),
                  icon: CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        theme.colorScheme.primary.withValues(alpha: 0.14),
                    child: Icon(
                      switch (themeMode) {
                        ThemeMode.light => Icons.light_mode_rounded,
                        ThemeMode.dark => Icons.dark_mode_rounded,
                        ThemeMode.system => Icons.brightness_auto_rounded,
                      },
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.space16),

            // 2. Balance hero card with subtle indigo gradient
            AppCard(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryGradientEnd],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total balance',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: AppConstants.space8),
                  BigAmountText(
                    paise: 0,
                    colorOverride: Colors.white,
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: AppConstants.space16),
                  Row(
                    children: [
                      const Expanded(
                        child: _HeroStat(
                          label: 'Spent this month',
                          paise: 0,
                        ),
                      ),
                      const Expanded(
                        child: _HeroStat(
                          label: 'Income this month',
                          paise: 0,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.space16),

            // 3. Two half-width summary cards: Today's habits & Friends
            Row(
              children: [
                Expanded(
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _ModuleBadge(
                              icon: Icons.check_circle_rounded,
                              color: AppColors.habitsTint,
                            ),
                            const SizedBox(width: AppConstants.space8),
                            Expanded(
                              child: Text(
                                "Today's habits",
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.space12),
                        Text('0 / 0 done', style: theme.textTheme.bodyLarge),
                        Text('Phase 3', style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppConstants.space12),
                Expanded(
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _ModuleBadge(
                              icon: Icons.people_rounded,
                              color: AppColors.friendsTint,
                            ),
                            const SizedBox(width: AppConstants.space8),
                            Expanded(
                              child: Text(
                                'Friends',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.space12),
                        BigAmountText(
                          paise: 0,
                          tone: AmountTone.income,
                          style: theme.textTheme.bodyLarge,
                        ),
                        Text('You will get', style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.space24),

            // 4. Up next reminders card
            const SectionHeader(title: 'Up next'),
            const SizedBox(height: AppConstants.space8),
            AppCard(
              child: Row(
                children: [
                  const _ModuleBadge(
                    icon: Icons.notifications_rounded,
                    color: AppColors.remindersTint,
                  ),
                  const SizedBox(width: AppConstants.space12),
                  Expanded(
                    child: Text(
                      'No upcoming reminders yet',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.space24),

            // 5. Pinned notes placeholder
            const SectionHeader(title: 'Pinned notes'),
            const SizedBox(height: AppConstants.space8),
            AppCard(
              child: Row(
                children: [
                  const _ModuleBadge(
                    icon: Icons.sticky_note_2_rounded,
                    color: AppColors.notesTint,
                  ),
                  const SizedBox(width: AppConstants.space12),
                  Expanded(
                    child: Text(
                      'Pin important notes in Phase 6 to see them here.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.space24),

            // 6. Quick actions row
            const SectionHeader(title: 'Quick actions'),
            const SizedBox(height: AppConstants.space12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _QuickActionButton(
                  icon: Icons.remove_circle_outline_rounded,
                  label: 'Expense',
                  color: AppColors.moneyTint,
                  onTap: () => _showPhaseNotice(context, 'Add expense'),
                ),
                _QuickActionButton(
                  icon: Icons.check_rounded,
                  label: 'Habit',
                  color: AppColors.habitsTint,
                  onTap: () => _showPhaseNotice(context, 'Habit check'),
                ),
                _QuickActionButton(
                  icon: Icons.swap_horiz_rounded,
                  label: 'Friend',
                  color: AppColors.friendsTint,
                  onTap: () => _showPhaseNotice(context, 'Friend entry'),
                ),
                _QuickActionButton(
                  icon: Icons.edit_note_rounded,
                  label: 'Note',
                  color: AppColors.notesTint,
                  onTap: () => _showPhaseNotice(context, 'New note'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showPhaseNotice(BuildContext context, String actionName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$actionName will be wired up in its feature phase.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.paise});

  final String label;
  final int paise;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.78),
          ),
        ),
        const SizedBox(height: AppConstants.space4),
        BigAmountText(
          paise: paise,
          colorOverride: Colors.white,
          style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}

class _ModuleBadge extends StatelessWidget {
  const _ModuleBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 18, color: color),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.cardRadius),
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            Container(
              width: AppConstants.minTapTarget,
              height: AppConstants.minTapTarget,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: AppConstants.space8),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
