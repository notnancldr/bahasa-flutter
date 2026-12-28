import 'dart:math' as math;

import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/flame_icon.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/deck_progress_data.dart';

class ProgressCalendarHeatmap extends StatelessWidget {
  const ProgressCalendarHeatmap({
    super.key,
    required this.month,
    required this.progress,
    required this.metricType,
    required this.onDayTap,
  });

  final DateTime month;
  final DeckProgressData progress;
  final DeckProgressMetricType metricType;
  final ValueChanged<DeckPeriodStats> onDayTap;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :isDark, :l) = WidgetVars.of(context);
    final first = DateTime(month.year, month.month);
    final leading = first.weekday - DateTime.monday;
    final count = DateUtils.getDaysInMonth(month.year, month.month);
    final weeks = ((leading + count) / 7).ceil();
    final weekday = DateFormat.E(Localizations.localeOf(context).languageCode);
    final isAccuracy = metricType == DeckProgressMetricType.accuracy;
    final accent = isDark ? AppColors.accuracyBlue : AppColors.accuracyTeal;
    final base = isDark
        ? Color.alphaBlend(
            AppColors.accuracyIndigo.withValues(alpha: .07),
            c.surfaceContainer,
          )
        : c.surfaceContainerLow;
    Color shade(double intensity) => Color.alphaBlend(
      (isDark ? AppColors.accuracyBlue : AppColors.primaryDark).withValues(
        alpha: .10 + intensity * (isDark ? .32 : .28),
      ),
      base,
    );

    Widget tile(int index) {
      final day = DateTime(month.year, month.month, index - leading + 1);
      final stat = progress.dayStat(day);
      final current = day.month == month.month;
      final today = DateUtils.isSameDay(progress.referenceDate, day);
      final active = stat.hasActivity;
      final intensity = !active
          ? 0.0
          : isAccuracy
          ? stat.accuracy
          : stat.activeTimeMs / 300000;
      final color = active ? shade(intensity.clamp(0, 1)) : base;
      final value = !active
          ? l.deck_progress_empty_day
          : isAccuracy && stat.cardsPracticed > 0
          ? l.deck_progress_accurate_percent(stat.accuracyPercent)
          : l.deck_history_minutes_badge(stat.activeMinutes);
      final date = MaterialLocalizations.of(context).formatFullDate(day);
      final label = today ? '${l.deck_history_time_today}, $date' : date;
      return _DayTile(
        key: ValueKey(day),
        day: day.day,
        label: '$label, $value',
        fill: current || today ? color : color.withValues(alpha: .45),
        current: current,
        today: today,
        active: active,
        onTap: () => onDayTap(stat),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final height = math.max(
          (constraints.maxWidth / 7).clamp(46.0, 72.0),
          MediaQuery.textScalerOf(context).scale(12) + 34,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (var i = 1; i <= 7; i++)
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          weekday.format(progress.weekdayDate(i)),
                          style: t.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            for (int week = 0; week < weeks; week++)
              SizedBox(
                height: height,
                child: Row(
                  children: [
                    for (int i = 0; i < 7; i++)
                      Expanded(child: tile(week * 7 + i)),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 14,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        border: Border.all(color: accent, width: 1.5),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(l.deck_history_time_today, style: t.labelMedium),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(isAccuracy ? '0%' : '0', style: t.labelMedium),
                    for (var i = 0; i < 5; i++)
                      Container(
                        width: 11,
                        height: 11,
                        margin: const EdgeInsets.only(left: 4),
                        decoration: BoxDecoration(
                          color: shade(i / 4),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    const SizedBox(width: 4),
                    Text(
                      isAccuracy
                          ? '100%'
                          : '${l.deck_history_minutes_badge(5)}+',
                      style: t.labelMedium,
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    super.key,
    required this.day,
    required this.label,
    required this.fill,
    required this.current,
    required this.today,
    required this.active,
    required this.onTap,
  });

  final int day;
  final String label;
  final Color fill;
  final bool current;
  final bool today;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :isDark) = WidgetVars.of(context);
    final accent = isDark ? AppColors.accuracyBlue : AppColors.accuracyTeal;
    final radius = BorderRadius.circular(9);
    final border = today
        ? accent
        : c.onSurface.withValues(alpha: current ? .20 : .08);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(2.5),
            child: Ink(
              decoration: BoxDecoration(
                color: fill,
                gradient: today
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.alphaBlend(
                            AppColors.accuracyBlue.withValues(alpha: .18),
                            fill,
                          ),
                          Color.alphaBlend(
                            AppColors.accuracyIndigo.withValues(alpha: .18),
                            fill,
                          ),
                        ],
                      )
                    : null,
                borderRadius: radius,
                border: Border.all(color: border, width: today ? 1.6 : 1),
                boxShadow: today
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: .25),
                          blurRadius: 10,
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: 3,
                    right: 5,
                    left: 3,
                    child: Align(
                      alignment: Alignment.topRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$day',
                          style: t.labelMedium?.copyWith(
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            color: current || today
                                ? c.onSurface
                                : c.onSurfaceVariant.withValues(alpha: .72),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (active)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: today ? 4 : 8,
                      child: Center(
                        child: today
                            ? const FlameIcon(streakCount: 1, size: 15)
                            : Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDark
                                      ? c.onSurface
                                      : AppColors.accuracyTeal,
                                ),
                              ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
