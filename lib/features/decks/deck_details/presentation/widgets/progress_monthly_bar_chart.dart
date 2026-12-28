import 'dart:math' as math;

import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/deck_progress_data.dart';

/// A full year of labelled bars with touch targets wide enough for month names.
class ProgressMonthlyBarChart extends StatelessWidget {
  const ProgressMonthlyBarChart({
    super.key,
    required this.year,
    required this.progress,
    required this.metricType,
    required this.onMonthTap,
  });

  final int year;
  final DeckProgressData progress;
  final DeckProgressMetricType metricType;
  final ValueChanged<DeckPeriodStats> onMonthTap;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l, :isDark) = WidgetVars.of(context);
    final label = DateFormat.MMM(Localizations.localeOf(context).languageCode);
    final points = List.generate(
      12,
      (i) => progress.monthStat(DateTime(year, i + 1)),
    );
    final accuracy = metricType == DeckProgressMetricType.accuracy;
    final maxMinutes = points.fold(
      1,
      (value, point) => math.max(value, point.activeMinutes),
    );
    final accent = isDark ? AppColors.accuracyBlue : AppColors.accuracyTeal;

    Widget bar(DeckPeriodStats point) {
      final date = point.date;
      final current = DateUtils.isSameMonth(date, progress.referenceDate);
      final hasScore = point.cardsPracticed > 0;
      final value = accuracy
          ? (hasScore ? '${point.accuracyPercent}%' : '—')
          : l.deck_history_minutes_badge(point.activeMinutes);
      final ratio = accuracy
          ? point.accuracy
          : point.activeMinutes / maxMinutes;
      return OutlinedButton(
        onPressed: () => onMonthTap(point),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          backgroundColor: current ? c.primaryContainer : c.surfaceContainer,
          side: BorderSide(color: current ? accent : c.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.format(date), style: t.labelLarge),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: t.titleMedium),
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: ratio,
                color: accent,
                backgroundColor: c.onSurface.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final large = MediaQuery.textScalerOf(context).scale(14) > 19;
        final columns = large || constraints.maxWidth < 300 ? 2 : 3;
        const gap = 8.0;
        final width = (constraints.maxWidth - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final point in points)
              SizedBox(width: width, child: bar(point)),
          ],
        );
      },
    );
  }
}
