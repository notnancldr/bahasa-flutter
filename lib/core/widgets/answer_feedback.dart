import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion_scope.dart';

/// Give each accepted answer or operation its own key.
class AnswerFeedback extends StatelessWidget {
  const AnswerFeedback({
    super.key,
    required this.success,
    required this.child,
    this.circle = false,
    this.borderOnly = false,
  });
  final bool success, circle, borderOnly;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final color = success
        ? const Color(0xff43985b)
        : Theme.of(context).colorScheme.error;
    final border = BorderRadius.circular(circle ? 999 : 16);
    return MotionOnce(
      duration: Duration(
        milliseconds: success ? (borderOnly ? 280 : 320) : 300,
      ),
      child: child,
      builder: (context, t, child) {
        final phase = (t * 320 / 260).clamp(0.0, 1.0);
        final pop = phase < .4
            ? Curves.easeOutCubic.transform(phase / .4)
            : 1 - Curves.easeInOut.transform((phase - .4) / .6);
        const points = [0.0, -6.0, 5.0, -3.0, 2.0, 0.0];
        final i = math.min((t * 5).floor(), 4);
        final x =
            points[i] +
            (points[i + 1] - points[i]) * Curves.easeInOut.transform(t * 5 - i);
        return Transform.translate(
          offset: Offset(success ? 0 : x, 0),
          child: Transform.scale(
            scale: success && !borderOnly ? 1 + .06 * pop : 1,
            child: Stack(
              alignment: Alignment.center,
              children: [
                child!,
                if (t < 1)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ClipRRect(
                        borderRadius: border,
                        child: success && !borderOnly
                            ? Transform.scale(
                                scale: Curves.easeOut.transform(t) * 1.35,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      width: 3,
                                      color: color.withValues(
                                        alpha: .7 * (1 - t),
                                      ),
                                    ),
                                    color: color.withValues(
                                      alpha: .20 * (1 - t),
                                    ),
                                  ),
                                ),
                              )
                            : DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: border,
                                  border: Border.all(
                                    width: 2,
                                    color: color.withValues(
                                      alpha:
                                          1 -
                                          Curves.easeInOut.transform(
                                            success
                                                ? t
                                                : (t * 300 / 250).clamp(
                                                    0.0,
                                                    1.0,
                                                  ),
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
