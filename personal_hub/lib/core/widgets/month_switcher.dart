import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';

/// Compact `< December 2026 >` bar with an optional filter action button.
class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({
    super.key,
    required this.month,
    required this.onPrevious,
    required this.onNext,
    this.onFilter,
    this.filterActive = false,
  });

  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onFilter;
  final bool filterActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppColors.accent(context);

    return Row(
      children: [
        IconButton(
          onPressed: onPrevious,
          tooltip: 'Previous month',
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Text(
            DateHelpers.formatMonthYear(month),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
        ),
        IconButton(
          onPressed: onNext,
          tooltip: 'Next month',
          icon: const Icon(Icons.chevron_right_rounded),
        ),
        if (onFilter != null) ...[
          const SizedBox(width: AppConstants.space4),
          IconButton(
            onPressed: onFilter,
            tooltip: 'Filter',
            icon: Icon(
              filterActive ? Icons.filter_alt_rounded : Icons.filter_list_rounded,
              color: filterActive ? accent : null,
            ),
          ),
        ],
      ],
    );
  }
}
