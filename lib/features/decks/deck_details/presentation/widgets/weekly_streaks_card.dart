import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/flame_icon.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/deck_progress_data.dart';

class WeeklyStreaksCard extends StatelessWidget {
  const WeeklyStreaksCard({
    super.key,
    required this.progress,
    required this.onDayTap,
  });

  final DeckProgressData progress;
  final ValueChanged<DeckPeriodStats> onDayTap;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l, :s, :isDark) = WidgetVars.of(context);
    final days = List.generate(
      7,
      (i) => progress.dayStat(progress.weekdayDate(i + 1)),
    );
    final count = days.where((day) => day.hasActivity).length;
    final label = DateFormat.E(Localizations.localeOf(context).languageCode);
    final cool = isDark ? AppColors.accuracyMint : AppColors.primaryDark;
    final warm = isDark ? s.streakDark : s.streakShadow;
    final base = isDark
        ? AppColors.darkSurfaceElevated
        : c.surfaceContainerLowest;
    return Container(
      padding: const EdgeInsets.all(1.2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cool, c.outlineVariant, c.outlineVariant, warm],
          stops: const [0, .4, .65, 1],
        ),
        boxShadow: [
          if (isDark) ...[
            BoxShadow(
              color: cool.withValues(alpha: .10),
              blurRadius: 16,
              offset: const Offset(-3, -2),
            ),
            BoxShadow(
              color: warm.withValues(alpha: .10),
              blurRadius: 14,
              offset: const Offset(3, 3),
            ),
          ],
        ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(cool.withValues(alpha: .13), base),
              base,
              Color.alphaBlend(s.streakDark.withValues(alpha: .16), base),
            ],
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l.deck_progress_weekly_streaks_title,
                      style: t.titleMedium?.copyWith(fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$count/7',
                    style: t.titleSmall?.copyWith(
                      color: isDark ? c.primary : AppColors.accuracyTeal,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  for (final day in days)
                    Expanded(
                      child: _Weekday(
                        day: day,
                        label: label.format(day.date),
                        isToday:
                            day.date.weekday == progress.referenceDate.weekday,
                        onTap: () => onDayTap(day),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: c.onSurface.withValues(alpha: .045),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(19),
                ),
              ),
              child: Text(l.deck_progress_weekly_hint, style: t.labelMedium),
            ),
          ],
        ),
      ),
    );
  }
}

class _Weekday extends StatelessWidget {
  const _Weekday({
    required this.day,
    required this.label,
    required this.isToday,
    required this.onTap,
  });

  final DeckPeriodStats day;
  final String label;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :isDark, :s, :l) = WidgetVars.of(context);
    final accent = isDark ? c.primary : AppColors.accuracyTeal;
    final fullDate = MaterialLocalizations.of(context).formatFullDate(day.date);
    final active = day.hasActivity;
    final summary = day.cardsPracticed > 0
        ? l.deck_history_score_badge(day.correctAnswer, day.cardsPracticed)
        : active
        ? l.deck_history_minutes_badge(day.activeMinutes)
        : l.deck_progress_empty_day;
    return Semantics(
      button: true,
      label: '$fullDate, $summary',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(2, 6, 2, 10),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: t.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isToday ? accent : c.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 25,
                  alignment: Alignment.center,
                  decoration: active
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: s.streakDark.withValues(alpha: .25),
                              blurRadius: 10,
                            ),
                          ],
                        )
                      : null,
                  child: FlameIcon(
                    streakCount: active ? 1 : 0,
                    size: active ? 25 : 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
