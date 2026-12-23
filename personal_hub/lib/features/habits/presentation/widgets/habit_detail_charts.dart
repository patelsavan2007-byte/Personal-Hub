import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/features/habits/data/models/habit.dart';
import 'package:personal_hub/features/habits/domain/habit_stats.dart';
import 'package:personal_hub/features/habits/domain/habit_streak.dart';

/// Score line chart built with fl_chart (zero decorative animation).
class HabitScoreLineChart extends StatelessWidget {
  const HabitScoreLineChart({
    super.key,
    required this.points,
    required this.color,
  });

  final List<PeriodPoint> points;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final secondary = AppColors.secondaryText(context);
    final divider = AppColors.divider(context);

    return SizedBox(
      height: 180,
      child: LineChart(
        duration: Duration.zero,
        LineChartData(
          minY: 0,
          maxY: 100,
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: 25,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: divider, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: 50,
                getTitlesWidget: (v, _) => Text(
                  '${v.toInt()}',
                  style: TextStyle(fontSize: 10, color: secondary),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 24,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= points.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      points[i].label,
                      style: TextStyle(fontSize: 10, color: secondary),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < points.length; i++)
                  FlSpot(i.toDouble(), points[i].value),
              ],
              isCurved: false,
              color: color,
              barWidth: 2.5,
              dotData: const FlDotData(show: true),
            ),
          ],
        ),
      ),
    );
  }
}

/// History bar chart built with fl_chart (zero decorative animation).
class HabitHistoryBarChart extends StatelessWidget {
  const HabitHistoryBarChart({
    super.key,
    required this.points,
    required this.color,
  });

  final List<PeriodPoint> points;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final secondary = AppColors.secondaryText(context);
    final divider = AppColors.divider(context);
    final maxVal = points.fold<double>(
      1,
      (prev, e) => e.value > prev ? e.value : prev,
    );

    return SizedBox(
      height: 170,
      child: BarChart(
        duration: Duration.zero,
        BarChartData(
          minY: 0,
          maxY: (maxVal * 1.15).ceilToDouble().clamp(1, 10000),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: divider, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (v, _) => Text(
                  v == v.roundToDouble() ? '${v.toInt()}' : '',
                  style: TextStyle(fontSize: 10, color: secondary),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= points.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      points[i].label,
                      style: TextStyle(fontSize: 10, color: secondary),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < points.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: points[i].value,
                    width: points.length <= 7 ? 18 : 10,
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Grid of recent 16 weeks x 7 weekdays.
class HabitCalendarGrid extends StatelessWidget {
  const HabitCalendarGrid({
    super.key,
    required this.habit,
    required this.logsByDateKey,
    required this.today,
    required this.color,
  });

  final Habit habit;
  final Map<String, HabitLog> logsByDateKey;
  final DateTime today;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const weeks = 16;
    final t = DateHelpers.dateOnly(today);
    final currentWeekStart = DateTime(t.year, t.month, t.day - (t.weekday - 1));
    final firstMonday = DateTime(
      currentWeekStart.year,
      currentWeekStart.month,
      currentWeekStart.day - (weeks - 1) * 7,
    );
    final emptyColor = AppColors.raised(context);
    final secondary = AppColors.secondaryText(context);
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              for (var r = 0; r < 7; r++)
                SizedBox(
                  height: 18,
                  width: 18,
                  child: Center(
                    child: Text(
                      labels[r],
                      style: TextStyle(fontSize: 10, color: secondary),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
          for (var w = 0; w < weeks; w++)
            Column(
              children: [
                for (var r = 0; r < 7; r++)
                  Builder(
                    builder: (_) {
                      final d = DateTime(
                        firstMonday.year,
                        firstMonday.month,
                        firstMonday.day + w * 7 + r,
                      );
                      final isFuture = d.isAfter(t);
                      final log = logsByDateKey[DateHelpers.toIsoDay(d)];
                      final done = HabitStatsCalculator.isCompletedLog(habit, log);
                      final skipped = log?.status == HabitLogStatus.skipped;
                      final bg = isFuture
                          ? Colors.transparent
                          : done
                              ? color
                              : skipped
                                  ? AppColors.warning(context).withValues(alpha: 0.4)
                                  : emptyColor;
                      return Container(
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(2),
                          border: d == t
                              ? Border.all(
                                  color: Theme.of(context).colorScheme.onSurface,
                                  width: 1,
                                )
                              : null,
                        ),
                      );
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Top streak runs shown as horizontal proportional bars.
class BestStreaksList extends StatelessWidget {
  const BestStreaksList({
    super.key,
    required this.runs,
    required this.color,
  });

  final List<StreakRun> runs;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (runs.isEmpty) {
      return Text(
        'No completed streaks yet.',
        style: Theme.of(context).textTheme.bodySmall,
      );
    }
    final maxLen = runs.first.length.clamp(1, 10000);
    final secondary = AppColors.secondaryText(context);

    return Column(
      children: runs.map((run) {
        final fraction = (run.length / maxLen).clamp(0.08, 1.0);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppConstants.space4),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                child: Text(
                  DateHelpers.formatMonthDay(run.start),
                  style: TextStyle(fontSize: 11, color: secondary),
                ),
              ),
              Expanded(
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(
                      height: 18,
                      decoration: BoxDecoration(
                        color: AppColors.raised(context),
                        borderRadius: BorderRadius.circular(AppConstants.tableRadius),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: fraction,
                      child: Container(
                        height: 18,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.8),
                          borderRadius:
                              BorderRadius.circular(AppConstants.tableRadius),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${run.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 64,
                child: Text(
                  DateHelpers.formatMonthDay(run.end),
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 11, color: secondary),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Custom painted dot matrix by weekday (rows) and month (columns).
class HabitFrequencyDotMatrix extends StatelessWidget {
  const HabitFrequencyDotMatrix({
    super.key,
    required this.matrix,
    required this.color,
  });

  final Map<int, Map<int, int>> matrix;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final secondary = AppColors.secondaryText(context);
    var maxCount = 1;
    for (final row in matrix.values) {
      for (final c in row.values) {
        if (c > maxCount) maxCount = c;
      }
    }
    return SizedBox(
      height: 168,
      width: double.infinity,
      child: CustomPaint(
        painter: _FrequencyPainter(
          matrix: matrix,
          maxCount: maxCount,
          color: color,
          labelColor: secondary,
        ),
      ),
    );
  }
}

class _FrequencyPainter extends CustomPainter {
  _FrequencyPainter({
    required this.matrix,
    required this.maxCount,
    required this.color,
    required this.labelColor,
  });

  final Map<int, Map<int, int>> matrix;
  final int maxCount;
  final Color color;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const monthLabels = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
    const leftPad = 32.0;
    const topPad = 18.0;
    final colW = (size.width - leftPad) / 12;
    final rowH = (size.height - topPad) / 7;
    final maxR = math.min(colW, rowH) * 0.42;

    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (var m = 0; m < 12; m++) {
      tp.text = TextSpan(
        text: monthLabels[m],
        style: TextStyle(fontSize: 10, color: labelColor),
      );
      tp.layout();
      tp.paint(canvas, Offset(leftPad + m * colW + (colW - tp.width) / 2, 0));
    }

    final dotPaint = Paint()..style = PaintingStyle.fill;
    for (var w = 0; w < 7; w++) {
      tp.text = TextSpan(
        text: dayLabels[w],
        style: TextStyle(fontSize: 10, color: labelColor),
      );
      tp.layout();
      tp.paint(canvas, Offset(0, topPad + w * rowH + (rowH - tp.height) / 2));

      for (var m = 0; m < 12; m++) {
        final count = matrix[m + 1]?[w + 1] ?? 0;
        final cx = leftPad + m * colW + colW / 2;
        final cy = topPad + w * rowH + rowH / 2;
        if (count == 0) {
          dotPaint.color = labelColor.withValues(alpha: 0.25);
          canvas.drawCircle(Offset(cx, cy), 1.6, dotPaint);
        } else {
          final ratio = count / maxCount;
          final r = (maxR * 0.35) + (maxR * 0.65 * ratio);
          dotPaint.color = color.withValues(alpha: 0.35 + 0.65 * ratio);
          canvas.drawCircle(Offset(cx, cy), r, dotPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_FrequencyPainter old) =>
      old.matrix != matrix || old.color != color || old.labelColor != labelColor;
}
