import 'package:bahasa/core/widgets/streak_glow.dart';

import 'dart:math' as math;

import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/flame_icon.dart';
import 'package:flutter/material.dart';

import '../../domain/entities/deck_progress_data.dart';

/// Hero metric section at the top of the Deck Progress page.
///
/// Renders either the Streak / Active Time overview or the Accuracy overview
/// depending on [metricType].
class ProgressHeroHeader extends StatelessWidget {
  /// Which metric this page emphasizes.
  final DeckProgressMetricType metricType;

  /// Loaded progress data for the deck.
  final DeckProgressData progress;

  /// Creates a [ProgressHeroHeader].
  const ProgressHeroHeader({
    super.key,
    required this.metricType,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l, :s, :isDark) = WidgetVars.of(context);

    if (metricType == DeckProgressMetricType.streak) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StreakGlow(
            activeDate:
                progress.streakCount > 0 &&
                    progress.dayStat(progress.referenceDate).hasActivity
                ? progress.referenceDate
                : null,
            child: FlameIcon(streakCount: progress.streakCount, size: 132),
          ),
          const SizedBox(height: 12),
          Text(
            '${progress.streakCount}',
            style: t.displaySmall?.copyWith(
              fontWeight: FontWeight.w900,
              fontSize: 34,
              color: c.onSurface,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l.deck_progress_streaks_label,
            style: t.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 22,
              color: c.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l.deck_progress_active_comparison_vs_last_month(
              progress.thisMonthActiveMinutes,
              progress.lastMonthActiveMinutes,
            ),
            textAlign: TextAlign.center,
            style: t.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: c.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    final today = progress.referenceDate;
    final current = progress.monthStat(today);
    final previous = progress.monthStat(DateTime(today.year, today.month - 1));
    final hasData = current.cardsPracticed > 0;
    final canCompare = hasData && previous.cardsPracticed > 0;
    final diff = current.accuracyPercent - previous.accuracyPercent;
    final (icon, color) = switch (canCompare ? diff : 0) {
      > 0 => (
        Icons.trending_up_rounded,
        isDark ? s.success : Color.lerp(s.success, c.onSurface, .7)!,
      ),
      < 0 => (
        Icons.trending_down_rounded,
        isDark ? c.error : c.onErrorContainer,
      ),
      _ => (
        canCompare ? Icons.trending_flat_rounded : Icons.calendar_today_rounded,
        isDark ? c.primary : AppColors.accuracyTeal,
      ),
    };
    final caption = !hasData
        ? l.deck_progress_no_practice
        : canCompare
        ? l.deck_progress_comparison_vs_last_month(
            diff > 0 ? '+$diff' : '$diff',
            previous.accuracyPercent,
          )
        : l.deck_history_score_badge(
            current.correctAnswer,
            current.cardsPracticed,
          );

    final reduced = MediaQuery.disableAnimationsOf(context);
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          key: ValueKey(reduced),
          duration: reduced ? Duration.zero : const Duration(milliseconds: 350),
          tween: Tween(
            begin: reduced ? current.accuracy : 0.0,
            end: current.accuracy,
          ),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => Semantics(
            label: hasData ? '${current.accuracyPercent}%' : '—',
            excludeSemantics: true,
            child: Column(
              children: [
                CustomPaint(
                  size: const Size.square(94),
                  painter: _AccuracyRings(value, isDark),
                ),
                const SizedBox(height: 10),
                Text(
                  hasData
                      ? '${value == current.accuracy ? current.accuracyPercent : (100 * value).round()}%'
                      : '—',
                  style: t.displaySmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontSize: 34,
                    height: 1.1,
                    color: isDark ? c.onPrimaryContainer : c.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          l.deck_progress_accuracy_subtitle,
          textAlign: TextAlign.center,
          style: t.titleMedium,
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .09),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: .24)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  caption,
                  textAlign: TextAlign.center,
                  style: t.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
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

class _AccuracyRings extends CustomPainter {
  const _AccuracyRings(this.fraction, this.dark);

  final double fraction;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final center = bounds.center;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 9;
    final gradient = LinearGradient(
      begin: const Alignment(-.5, -.84),
      end: const Alignment(.6, .84),
      colors: [
        dark ? AppColors.accuracyMint : AppColors.accuracyTeal,
        AppColors.accuracyBlue,
        AppColors.accuracyIndigo,
      ],
    ).createShader(bounds);
    for (final radius in [41.0, 25.0, 9.0]) {
      paint
        ..shader = null
        ..color = AppColors.primaryDark.withValues(alpha: .19);
      canvas.drawCircle(center, radius, paint);
      if (fraction == 0 && radius != 9) continue;
      final circle = Rect.fromCircle(center: center, radius: radius);
      final sweep = 2 * math.pi * (radius == 9 ? 1 : fraction);
      paint
        ..shader = gradient
        ..color = Colors.white;
      if (dark) {
        paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
        paint.color = Colors.white.withValues(alpha: .45);
        canvas.drawArc(circle, -math.pi / 2, sweep, false, paint);
        paint.maskFilter = null;
        paint.color = Colors.white;
      }
      canvas.drawArc(circle, -math.pi / 2, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(_AccuracyRings old) =>
      old.fraction != fraction || old.dark != dark;
}
