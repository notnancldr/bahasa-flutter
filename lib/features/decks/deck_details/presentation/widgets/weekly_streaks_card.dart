import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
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
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);
    final days = [
      for (var i = 1; i <= 7; i++) progress.dayStat(progress.weekdayDate(i)),
    ];
    final count = days.where((day) => day.hasActivity).length;
    final label = DateFormat.E(Localizations.localeOf(context).languageCode);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        border: Border.all(color: c.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.deck_progress_weekly_streaks_title,
                  style: t.titleMedium,
                ),
              ),
              Text('$count/7', style: t.titleSmall?.copyWith(color: c.primary)),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              final width = (box.maxWidth / 7).clamp(48.0, 100.0);
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final day in days)
                      SizedBox(
                        width: width,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => onDayTap(day),
                          child: Semantics(
                            label:
                                '${MaterialLocalizations.of(context).formatFullDate(day.date)}, ${day.hasActivity ? l.deck_history_minutes_badge(day.activeMinutes) : l.deck_progress_empty_day}',
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Column(
                                children: [
                                  Icon(
                                    day.hasActivity
                                        ? Icons.local_fire_department_rounded
                                        : Icons.circle,
                                    size: 25,
                                    color: day.hasActivity
                                        ? AppColors.streakDark
                                        : c.surfaceContainerHighest,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    label.format(day.date),
                                    style: t.labelMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          Text(l.deck_progress_weekly_hint, style: t.labelMedium),
        ],
      ),
    );
  }
}
