import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/widgets/score_ring.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';

/// Compact table row: [ScoreRing] + colored habit name + day check cells.
class HabitTableRow extends StatelessWidget {
  const HabitTableRow({
    super.key,
    required this.habit,
    required this.score,
    required this.daysNewestFirst,
    required this.logsByDateKey,
    required this.cellWidth,
    required this.onOpenDetail,
    required this.onTapCell,
    required this.onLongPressCell,
    this.showDragHandle = false,
  });

  final Habit habit;
  final int score;
  final List<DateTime> daysNewestFirst;
  final Map<String, HabitLog> logsByDateKey;
  final double cellWidth;
  final VoidCallback onOpenDetail;
  final void Function(DateTime date, HabitLog? log) onTapCell;
  final void Function(DateTime date, HabitLog? log) onLongPressCell;
  final bool showDragHandle;

  @override
  Widget build(BuildContext context) {
    final habitColor = Color(habit.colorValue);
    final secondary = AppColors.secondaryText(context);
    final divider = AppColors.divider(context);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(bottom: BorderSide(color: divider, width: 1)),
      ),
      child: Row(
        children: [
          if (showDragHandle)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Icon(Icons.drag_indicator_rounded, size: 18, color: secondary),
            ),
          Expanded(
            child: InkWell(
              onTap: onOpenDetail,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.space12,
                  vertical: AppConstants.space12,
                ),
                child: Row(
                  children: [
                    ScoreRing(percent: score, color: habitColor, size: 22),
                    const SizedBox(width: AppConstants.space8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            habit.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: habit.archived ? secondary : habitColor,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          if (habit.type == HabitType.measurable &&
                              habit.unit.isNotEmpty)
                            Text(
                              '${_formatMeasure(habit.targetValue)} ${habit.unit}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          for (final day in daysNewestFirst)
            _HabitDayCell(
              habit: habit,
              date: day,
              log: logsByDateKey[DateHelpers.toIsoDay(day)],
              width: cellWidth,
              color: habitColor,
              onTap: () => onTapCell(day, logsByDateKey[DateHelpers.toIsoDay(day)]),
              onLongPress: () =>
                  onLongPressCell(day, logsByDateKey[DateHelpers.toIsoDay(day)]),
            ),
        ],
      ),
    );
  }
}

class _HabitDayCell extends StatelessWidget {
  const _HabitDayCell({
    required this.habit,
    required this.date,
    required this.log,
    required this.width,
    required this.color,
    required this.onTap,
    required this.onLongPress,
  });

  final Habit habit;
  final DateTime date;
  final HabitLog? log;
  final double width;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final secondary = AppColors.secondaryText(context);
    final scheduled = habit.isScheduledOn(date);
    final status = log?.status;

    Widget child;
    if (status == HabitLogStatus.skipped) {
      child = Text(
        'SKIP',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 9,
              color: AppColors.warning(context),
              fontWeight: FontWeight.w600,
            ),
      );
    } else if (habit.type == HabitType.measurable) {
      final val = log?.value;
      if (val != null) {
        final met = habit.meetsTarget(val);
        child = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _formatMeasure(val),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: met ? color : secondary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
            if (habit.unit.isNotEmpty)
              Text(
                habit.unit,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 9,
                      color: secondary,
                    ),
              ),
          ],
        );
      } else {
        child = Icon(
          Icons.close_rounded,
          size: 16,
          color: scheduled
              ? secondary.withValues(alpha: 0.45)
              : secondary.withValues(alpha: 0.2),
        );
      }
    } else if (status == HabitLogStatus.done) {
      child = Icon(Icons.check_rounded, size: 20, color: color);
    } else {
      child = Icon(
        Icons.close_rounded,
        size: 16,
        color: scheduled
            ? secondary.withValues(alpha: 0.45)
            : secondary.withValues(alpha: 0.2),
      );
    }

    return Semantics(
      button: true,
      label: '${habit.name} on ${DateHelpers.formatMonthDay(date)}',
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          width: width,
          height: AppConstants.minTapTarget,
          child: Center(child: child),
        ),
      ),
    );
  }
}

String _formatMeasure(double v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toStringAsFixed(1);
}
