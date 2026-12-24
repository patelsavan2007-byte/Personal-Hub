import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_routes.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/formatters.dart';
import 'package:personal_hub/core/widgets/guest_upgrade_helper.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/friends/presentation/providers/friends_providers.dart';
import 'package:personal_hub/features/habits/presentation/providers/habits_providers.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/notes/presentation/providers/notes_providers.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:personal_hub/features/settings/data/models/user_settings.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';
import 'package:personal_hub/features/todos/todo_data.dart';

import 'home_preferences.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  DateTime? _lastBack;

  void _back(bool didPop, Object? result) {
    if (didPop) return;
    final now = DateTime.now();
    const interval = Duration(seconds: 2);
    if (_lastBack != null && now.difference(_lastBack!) < interval) {
      _lastBack = null;
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Press back again to exit'),
          duration: interval,
        ),
      );
  }

  void _open(String route) {
    _lastBack = null;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final guest = ref.watch(isGuestProvider);
    final now = DateTime.now();
    final settings = profile?.settings ?? const UserSettings();
    final details = profile != null && !settings.hideHomeDetails;
    final name = guest ? null : profile?.firstName;
    final greeting = DateHelpers.greetingForHour(now.hour);
    final theme = Theme.of(context).textTheme;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: _back,
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          DateHelpers.formatDayHeader(now),
                          style: theme.bodyMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Customize Home',
                        icon: const Icon(Icons.tune_rounded),
                        onPressed: profile == null
                            ? null
                            : () => customizeHome(context, ref),
                      ),
                      IconButton(
                        tooltip: 'More',
                        icon: const Icon(Icons.menu_rounded),
                        onPressed: () => _open(AppRoutes.more),
                      ),
                    ],
                  ),
                  Text(
                    name == null ? greeting : '$greeting, $name',
                    style: theme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1,
                    ),
                  ),
                  if (ref.watch(isOfflineOrPendingProvider))
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: OfflineChip(),
                    ),
                  const SizedBox(height: 24),
                  for (final section in settings.homeOrder)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _HomeCard(
                        section: section,
                        showDetails: details,
                        open: _open,
                      ),
                    ),
                  if (guest) ...[
                    const SizedBox(height: 20),
                    const GuestModeBanner(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeCard extends ConsumerWidget {
  const _HomeCard({
    required this.section,
    required this.showDetails,
    required this.open,
  });
  final HomeSection section;
  final bool showDetails;
  final ValueChanged<String> open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (path, icon, color) = switch (section) {
      HomeSection.habits => (
        AppRoutes.habits,
        Icons.task_alt_rounded,
        AppColors.income(context),
      ),
      HomeSection.money => (
        AppRoutes.money,
        Icons.account_balance_wallet_outlined,
        AppColors.accent(context),
      ),
      HomeSection.todos => (
        AppRoutes.todos,
        Icons.checklist_rounded,
        AppColors.itemPalette[6],
      ),
      HomeSection.friends => (
        AppRoutes.friends,
        Icons.people_outline_rounded,
        AppColors.itemPalette[11],
      ),
      HomeSection.notes => (
        AppRoutes.notes,
        Icons.sticky_note_2_outlined,
        AppColors.warning(context),
      ),
      HomeSection.reminders => (
        AppRoutes.reminders,
        Icons.notifications_active_outlined,
        AppColors.expense(context),
      ),
    };
    final theme = Theme.of(context);
    final tint = Color.alphaBlend(
      color.withValues(alpha: .14),
      theme.colorScheme.surface,
    );
    return Semantics(
      button: true,
      child: Material(
        color: tint,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => open(path),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.label,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (showDetails) ...[
                        const SizedBox(height: 3),
                        Text(
                          _summary(ref),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                          maxLines: section == HomeSection.friends ? 3 : 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_outward_rounded, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _summary(WidgetRef ref) {
    final sources = switch (section) {
      HomeSection.habits => [
        ref.watch(habitsStreamProvider),
        ref.watch(habitLogsStreamProvider),
      ],
      HomeSection.money => [ref.watch(transactionsStreamProvider)],
      HomeSection.todos => [ref.watch(todosProvider)],
      HomeSection.friends => [ref.watch(friendEntriesStreamProvider)],
      HomeSection.notes => [ref.watch(notesStreamProvider)],
      HomeSection.reminders => [ref.watch(remindersStreamProvider)],
    };
    if (sources.any((s) => s.hasError)) return 'Preview unavailable';
    if (sources.any((s) => !s.hasValue)) return 'Loading…';
    switch (section) {
      case HomeSection.habits:
        final counts = ref.watch(todayHabitsSummaryProvider);
        return counts.total == 0
            ? 'Nothing scheduled today'
            : '${counts.done} of ${counts.total} done today';
      case HomeSection.money:
        final spent = MoneyHelpers.formatPaise(
          ref.watch(currentMonthSummaryProvider).spentPaise,
          symbol: ref.watch(currencySymbolProvider),
        );
        return 'Spent this month  $spent';
      case HomeSection.todos:
        final tasks = ref
            .watch(todosProvider)
            .requireValue
            .where((t) => !t.done);
        if (tasks.isEmpty) return 'No open tasks';
        final lateCount = tasks.where((t) => t.overdue).length;
        return lateCount == 0
            ? '${tasks.length} open'
            : '${tasks.length} open · $lateCount overdue';
      case HomeSection.friends:
        final totals = ref.watch(friendsTotalsProvider);
        final symbol = ref.watch(currencySymbolProvider);
        String amount(int paise) =>
            MoneyHelpers.formatPaise(paise, symbol: symbol);
        return 'To collect ${amount(totals.youWillGetPaise)} · To pay ${amount(totals.youWillGivePaise)}';
      case HomeSection.notes:
        final note = ref.watch(recentActiveNotesProvider).firstOrNull;
        if (note == null) return 'No active notes';
        final title = note.title.trim().isEmpty ? 'Untitled' : note.title;
        return "${note.pinned ? 'Pinned' : 'Recent'} · $title";
      case HomeSection.reminders:
        final next = ref.watch(nextReminderProvider);
        return next == null
            ? 'Nothing coming up'
            : '${DateHelpers.formatEdited(next.next)} · ${next.reminder.title}';
    }
  }
}
