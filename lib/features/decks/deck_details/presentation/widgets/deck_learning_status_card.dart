import 'package:bahasa/core/widgets/motion_scope.dart';
import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';

import '../../domain/entities/deck_details_data.dart';

class DeckLearningStatusCard extends StatelessWidget {
  const DeckLearningStatusCard({super.key, required this.data});

  final DeckDetailsData data;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l, :s, :isDark) = WidgetVars.of(context);
    final colors = [
      c.outlineVariant,
      isDark ? AppColors.accuracyBlue : AppColors.accuracyTeal,
      s.success,
    ];
    final values = [data.newCount, data.learningCount, data.masteredCount];
    final labels = [
      l.deck_learning_new,
      l.deck_learning_learning,
      l.deck_learning_mastered,
    ];
    final total = data.cards.length;
    final learned = data.learnedCount;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.deck_learning_progress(learned, total),
                  style: t.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 9,
              child: total == 0
                  ? ColoredBox(color: c.surfaceContainerHighest)
                  : _LearningTrack(
                      limits: Offset(
                        values[0] / total,
                        (values[0] + values[1]) / total,
                      ),
                      colors: colors,
                      background: c.surfaceContainerHighest,
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (var i = 0; i < values.length; i++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: colors[i],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text('${labels[i]} · ${values[i]}', style: t.labelMedium),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LearningTrack extends StatelessWidget {
  const _LearningTrack({
    required this.limits,
    required this.colors,
    required this.background,
  });
  final Offset limits;
  final List<Color> colors;
  final Color background;
  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    Widget track(Offset bounds) => LayoutBuilder(
      builder: (context, box) {
        final cuts = [0.0, bounds.dx, bounds.dy, 1.0];
        return Stack(
          fit: StackFit.expand,
          children: [
            for (var i = 0; i < 3; i++)
              if (cuts[i + 1] > cuts[i])
                PositionedDirectional(
                  start: cuts[i] * box.maxWidth,
                  end: (1 - cuts[i + 1]) * box.maxWidth,
                  top: 0,
                  bottom: 0,
                  child: ColoredBox(color: colors[i]),
                ),
          ],
        );
      },
    );
    if (reduced) return track(limits);
    return ColoredBox(
      color: background,
      child: MotionOnce(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        builder: (_, t, child) => ClipRect(
          clipper: _SweepClip(t, Directionality.of(context)),
          child: child,
        ),
        child: TweenAnimationBuilder<Offset>(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          tween: Tween(begin: limits, end: limits),
          builder: (_, bounds, _) => track(bounds),
        ),
      ),
    );
  }
}

class _SweepClip extends CustomClipper<Rect> {
  const _SweepClip(this.t, this.dir);
  final double t;
  final TextDirection dir;
  @override
  Rect getClip(Size size) => Rect.fromLTWH(
    dir == TextDirection.rtl ? size.width * (1 - t) : 0,
    0,
    size.width * t,
    size.height,
  );
  @override
  bool shouldReclip(_SweepClip old) => t != old.t || dir != old.dir;
}
