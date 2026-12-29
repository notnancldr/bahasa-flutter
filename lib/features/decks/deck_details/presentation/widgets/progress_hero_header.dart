import 'dart:math' as math;

import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/streak_fire.dart';
import 'package:flutter/material.dart';

import '../../domain/entities/deck_progress_data.dart';

/// The same summary is shown on both progress views.
class ProgressHeroHeader extends StatelessWidget {
  const ProgressHeroHeader({
    super.key,
    required this.metricType,
    required this.progress,
  });
  final DeckProgressMetricType metricType;
  final DeckProgressData progress;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);
    final month = progress.monthStat(progress.referenceDate);
    final previous = progress.monthStat(
      DateTime(progress.referenceDate.year, progress.referenceDate.month - 1),
    );
    final difference = month.accuracyPercent - previous.accuracyPercent;
    final caption = month.cardsPracticed == 0
        ? l.deck_progress_no_practice
        : previous.cardsPracticed > 0
        ? l.deck_progress_comparison_vs_last_month(
            difference > 0 ? '+$difference' : '$difference',
            previous.accuracyPercent,
          )
        : null;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final streak = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StreakFire(
              activeDate:
                  progress.streakCount > 0 &&
                      progress.dayStat(progress.referenceDate).hasActivity
                  ? progress.referenceDate
                  : null,
              height: 48,
              sparkles: false,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${progress.streakCount}',
                style: t.displayLarge?.copyWith(
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          l.home_streakDays(progress.streakCount),
          textAlign: TextAlign.center,
          style: t.titleSmall,
        ),
        Text(
          l.deck_history_minutes_badge(month.activeMinutes),
          textAlign: TextAlign.center,
          style: t.labelMedium,
        ),
      ],
    );
    final accuracy = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(
            begin: reduced ? month.accuracy : 0,
            end: month.accuracy,
          ),
          duration: reduced ? Duration.zero : const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          builder: (_, value, _) => SizedBox.square(
            dimension: 86,
            child: CustomPaint(
              painter: _AccuracyRing(
                value,
                c.primary,
                c.surfaceContainerHighest,
              ),
              child: Center(
                child: Text(
                  month.cardsPracticed == 0 ? '—' : '${month.accuracyPercent}%',
                  style: t.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(l.deck_details_accuracy_label, style: t.titleSmall),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth < 280 ||
                  MediaQuery.textScalerOf(context).scale(16) > 24) {
                return Column(
                  children: [streak, const SizedBox(height: 16), accuracy],
                );
              }
              return Row(
                children: [
                  Expanded(child: streak),
                  Container(width: 1, height: 86, color: c.outlineVariant),
                  Expanded(child: accuracy),
                ],
              );
            },
          ),
          if (caption != null) ...[
            const SizedBox(height: 8),
            Text(caption, textAlign: TextAlign.center, style: t.labelMedium),
          ],
        ],
      ),
    );
  }
}

class _AccuracyRing extends CustomPainter {
  const _AccuracyRing(this.fraction, this.active, this.track);
  final double fraction;
  final Color active, track;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 5;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawCircle(center, radius, paint);
    if (fraction > 0) {
      paint.color = active;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        math.pi * 2 * fraction,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AccuracyRing old) =>
      old.fraction != fraction || old.active != active || old.track != track;
}
