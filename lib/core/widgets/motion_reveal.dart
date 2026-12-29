import 'package:flutter/material.dart';

import 'motion_scope.dart';

/// Built-in Flutter fade/slide/scale entrance with an optional timed delay.
class MotionReveal extends StatelessWidget {
  const MotionReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 300),
    this.offsetY = 0,
    this.startScale = 1,
    this.curve = Curves.easeOutCubic,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offsetY;
  final double startScale;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final total = delay + duration;
    return MotionOnce(
      duration: total,
      curve: Curves.linear,
      child: child,
      builder: (context, value, child) {
        final elapsed = value * total.inMicroseconds;
        final raw = ((elapsed - delay.inMicroseconds) / duration.inMicroseconds)
            .clamp(0.0, 1.0)
            .toDouble();
        final t = curve.transform(raw);
        return Opacity(
          opacity: raw,
          child: Transform.translate(
            offset: Offset(0, offsetY * (1 - t)),
            child: Transform.scale(
              scale: startScale + (1 - startScale) * t,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
