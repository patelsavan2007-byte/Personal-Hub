import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/formatters.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/big_amount_text.dart';
import 'package:personal_hub/core/widgets/guest_upgrade_helper.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/core/widgets/section_header.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/friends/presentation/providers/friends_providers.dart';
import 'package:personal_hub/features/friends/presentation/screens/friends_tab_view.dart';
import 'package:personal_hub/features/habits/presentation/providers/habits_providers.dart';
import 'package:personal_hub/features/habits/presentation/screens/habit_form_screen.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/money/presentation/screens/money_screen.dart';
import 'package:personal_hub/features/money/presentation/screens/transaction_form_screen.dart';
import 'package:personal_hub/features/notes/presentation/providers/notes_providers.dart';
import 'package:personal_hub/features/notes/presentation/screens/note_editor_screen.dart';
import 'package:personal_hub/features/reminders/data/models/reminder.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:personal_hub/features/reminders/presentation/screens/reminder_form_screen.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

/// Home Dashboard driven 100% by real Firestore streams (zero hard-coded data).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final profile = ref.watch(userProfileProvider).asData?.value;
    final firebaseUser = ref.watch(authStateProvider).asData?.value;
    final isGuest = ref.watch(isGuestProvider);
    final isOffline = ref.watch(isOfflineOrPendingProvider);

    final fullName = isGuest
        ? 'Guest'
        : ((profile?.displayName.isNotEmpty ?? false)
            ? profile!.displayName
            : (firebaseUser?.displayName ?? ''));
    final firstName = isGuest
        ? 'Guest'
        : (fullName.trim().isEmpty
            ? 'there'
            : fullName.trim().split(RegExp(r'\s+')).first);
    final photoUrl =
        isGuest ? null : (profile?.photoUrl ?? firebaseUser?.photoURL);
    final currencySymbol = AppConstants.symbolForCurrency(
      profile?.settings.currency ?? AppConstants.defaultCurrencyCode,
    );

    final balancePaise = ref.watch(currentBalancePaiseProvider);
    final monthSummary = ref.watch(currentMonthSummaryProvider);
    final habitStats = ref.watch(todayHabitsSummaryProvider);
    final friendsTotals = ref.watch(friendsTotalsProvider);
    final upNext = ref.watch(upcomingRemindersProvider);
    final pinnedNotes = ref.watch(pinnedNotesProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppConstants.space16),
          children: [
            // 1. Greeting row + avatar (opens Settings)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${DateHelpers.greetingForHour(now.hour)}, $firstName',
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppConstants.space4),
                      Row(
                        children: [
                          Text(
                            DateHelpers.formatShortDate(now),
                            style: theme.textTheme.bodySmall,
                          ),
                          if (isOffline) ...[
                            const SizedBox(width: AppConstants.space8),
                            const OfflineChip(),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => context.push('/settings'),
                  customBorder: const CircleBorder(),
                  child: Semantics(
                    button: true,
                    label: 'Open settings',
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: _UserAvatar(name: fullName, photoUrl: photoUrl),
                    ),
                  ),
                ),
              ],
            ),
            if (isGuest) ...[
              const SizedBox(height: AppConstants.space12),
              const GuestModeBanner(),
            ],
            const SizedBox(height: AppConstants.space16),

            // 2. Balance hero card
            AppCard(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryGradientEnd],
              ),
              onTap: () {
                ref.read(moneySegmentProvider.notifier).select(MoneySegment.spending);
                context.go('/money');
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current balance',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: AppConstants.space8),
                  BigAmountText(
                    paise: balancePaise,
                    currencySymbol: currencySymbol,
                    colorOverride: balancePaise < 0
                        ? const Color(0xFFFECDD3)
                        : Colors.white,
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: AppConstants.space16),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroStat(
                          label: 'Spent this month',
                          paise: monthSummary.spentPaise,
                          currencySymbol: currencySymbol,
                        ),
                      ),
                      Expanded(
                        child: _HeroStat(
                          label: 'Income this month',
                          paise: monthSummary.incomePaise,
                          currencySymbol: currencySymbol,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.space16),

            // 3. Today's habits & Friends cards
            Row(
              children: [
                Expanded(
                  child: AppCard(
                    onTap: () => context.go('/habits'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const _ModuleBadge(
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
                        Text(
                          habitStats.total == 0
                              ? 'None scheduled'
                              : '${habitStats.done} / ${habitStats.total} done',
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          habitStats.total == 0
                              ? 'Tap to add'
                              : (habitStats.done == habitStats.total
                                  ? 'All done today!'
                                  : '${habitStats.total - habitStats.done} remaining'),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppConstants.space12),
                Expanded(
                  child: AppCard(
                    onTap: () {
                      ref
                          .read(moneySegmentProvider.notifier)
                          .select(MoneySegment.friends);
                      context.go('/money');
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const _ModuleBadge(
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
                          paise: friendsTotals.youWillGetPaise,
                          currencySymbol: currencySymbol,
                          tone: AmountTone.income,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'You will get',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 2),
                        BigAmountText(
                          paise: friendsTotals.youWillGivePaise,
                          currencySymbol: currencySymbol,
                          tone: AmountTone.expense,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'You will give',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.space24),

            // 4. Up next reminders (next 3 enabled)
            SectionHeader(
              title: 'Up next',
              actionLabel: 'See all',
              onAction: () => context.go('/reminders'),
            ),
            const SizedBox(height: AppConstants.space8),
            AppCard(
              child: upNext.isEmpty
                  ? Row(
                      children: [
                        const _ModuleBadge(
                          icon: Icons.notifications_rounded,
                          color: AppColors.remindersTint,
                        ),
                        const SizedBox(width: AppConstants.space12),
                        Expanded(
                          child: Text(
                            'No upcoming reminders',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: upNext.map((r) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          onTap: () => openReminderForm(context, reminder: r),
                          leading: Icon(
                            r.kind == ReminderKind.alarm
                                ? Icons.alarm_rounded
                                : Icons.notifications_rounded,
                            color: AppColors.remindersTint,
                          ),
                          title: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: Text(
                            DateFormat('hh:mm a').format(r.dateTime),
                            style: theme.textTheme.bodySmall,
                          ),
                        );
                      }).toList(),
                    ),
            ),
            const SizedBox(height: AppConstants.space24),

            // 5. Pinned notes horizontal strip
            SectionHeader(
              title: 'Pinned notes',
              actionLabel: 'All notes',
              onAction: () => context.go('/notes'),
            ),
            const SizedBox(height: AppConstants.space8),
            if (pinnedNotes.isEmpty)
              AppCard(
                onTap: () => openNoteEditor(context),
                child: Row(
                  children: [
                    const _ModuleBadge(
                      icon: Icons.sticky_note_2_rounded,
                      color: AppColors.notesTint,
                    ),
                    const SizedBox(width: AppConstants.space12),
                    Expanded(
                      child: Text(
                        'Pin a note to keep it handy here.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: pinnedNotes.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppConstants.space12),
                  itemBuilder: (context, i) {
                    final note = pinnedNotes[i];
                    final tint = Color(note.colorValue);
                    return SizedBox(
                      width: 164,
                      child: AppCard(
                        backgroundColor:
                            tint.withValues(alpha: isDark ? 0.2 : 0.12),
                        onTap: () => openNoteEditor(context, note: note),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              note.title.isEmpty ? 'Untitled' : note.title,
                              style: theme.textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: Text(
                                note.body,
                                style: theme.textTheme.bodySmall,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: AppConstants.space24),

            // 6. Quick actions wired to real create forms
            const SectionHeader(title: 'Quick actions'),
            const SizedBox(height: AppConstants.space12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _QuickActionButton(
                  icon: Icons.remove_circle_outline_rounded,
                  label: 'Expense',
                  color: AppColors.moneyTint,
                  onTap: () => openTransactionForm(context),
                ),
                _QuickActionButton(
                  icon: Icons.check_rounded,
                  label: 'Habit',
                  color: AppColors.habitsTint,
                  onTap: () => openHabitForm(context),
                ),
                _QuickActionButton(
                  icon: Icons.swap_horiz_rounded,
                  label: 'Friend',
                  color: AppColors.friendsTint,
                  onTap: () => openAddFriendDialog(context, ref),
                ),
                _QuickActionButton(
                  icon: Icons.edit_note_rounded,
                  label: 'Note',
                  color: AppColors.notesTint,
                  onTap: () => openNoteEditor(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({required this.name, this.photoUrl});

  final String name;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    if (photoUrl != null && photoUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 20,
        backgroundImage: NetworkImage(photoUrl!),
        onBackgroundImageError: (_, _) {},
      );
    }
    return CircleAvatar(
      radius: 20,
      backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
      child: Text(
        AppFormatters.initials(name.isEmpty ? 'G' : name),
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.label,
    required this.paise,
    required this.currencySymbol,
  });

  final String label;
  final int paise;
  final String currencySymbol;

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
          currencySymbol: currencySymbol,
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
