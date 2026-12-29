import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/streak_fire.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class StreakSection extends StatelessWidget {
  const StreakSection({
    super.key,
    required this.streakCount,
    this.activeDate,
    this.onTap,
  });

  final int streakCount;
  final DateTime? activeDate;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = DateTime(
      today.year,
      today.month,
      today.day - today.weekday + 1,
    );
    final last = streakCount == 0
        ? null
        : DateUtils.isSameDay(activeDate, today)
        ? today
        : DateTime(today.year, today.month, today.day - 1);
    final first = last == null
        ? null
        : DateTime(last.year, last.month, last.day - streakCount + 1);
    final weekday = DateFormat.E(Localizations.localeOf(context).languageCode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: onTap != null,
          label: '${l.home_streakDays(streakCount)}. ${l.home_viewHistory}',
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  StreakFire(
                    activeDate: streakCount > 0 ? activeDate : null,
                    height: 112,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$streakCount',
                    style: t.displayLarge?.copyWith(
                      fontSize: 52,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      color: c.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.home_streakDays(streakCount),
                    textAlign: TextAlign.center,
                    style: t.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.home_viewHistory,
                    style: t.labelLarge?.copyWith(color: c.primary),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: l.home_weeklyStreak,
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: _Day(
                    label: weekday.format(
                      DateTime(monday.year, monday.month, monday.day + i),
                    ),
                    active:
                        first != null &&
                        last != null &&
                        !DateTime(
                          monday.year,
                          monday.month,
                          monday.day + i,
                        ).isBefore(first) &&
                        !DateTime(
                          monday.year,
                          monday.month,
                          monday.day + i,
                        ).isAfter(last),
                    today: DateUtils.isSameDay(
                      DateTime(monday.year, monday.month, monday.day + i),
                      today,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.label, required this.active, required this.today});
  final String label;
  final bool active, today;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 28,
          child: active
              ? const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.streakDark,
                  size: 26,
                )
              : DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                    border: today ? Border.all(color: scheme.outline) : null,
                  ),
                ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: today ? scheme.onSurface : scheme.onSurfaceVariant,
            fontWeight: today ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
