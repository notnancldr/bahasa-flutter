import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion_scope.dart';

class WaitingDots extends StatelessWidget {
  const WaitingDots({
    super.key,
    required this.color,
    this.count = 3,
    this.dotSize = 8,
    this.spacing = 8,
    this.pulseDuration = const Duration(milliseconds: 600),
    this.stagger = const Duration(milliseconds: 200),
  });

  final Color color;
  final int count;
  final double dotSize;
  final double spacing;
  final Duration pulseDuration;
  final Duration stagger;

  @override
  Widget build(BuildContext context) {
    final dotCount = count.clamp(0, 8).toInt();
    final pulseMicros = pulseDuration.inMicroseconds.clamp(1, 1 << 30).toInt();
    final staggerMicros = stagger.inMicroseconds.clamp(0, 1 << 30).toInt();
    final cycleMicros = pulseMicros + staggerMicros * dotCount;
    final reduced = MediaQuery.disableAnimationsOf(context);

    return MotionLoop(
      enabled: dotCount > 0,
      duration: Duration(microseconds: cycleMicros),
      builder: (context, progress, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < dotCount; i++) ...[
            if (i > 0) SizedBox(width: spacing),
            _WaitingDot(
              color: color,
              size: dotSize,
              opacity: reduced
                  ? .7
                  : _pulseValue(progress, cycleMicros, staggerMicros, i),
            ),
          ],
        ],
      ),
    );
  }

  double _pulseValue(
    double progress,
    int cycleMicros,
    int staggerMicros,
    int i,
  ) {
    final start = staggerMicros * i;
    final elapsed = progress * cycleMicros - start;
    final pulseMicros = pulseDuration.inMicroseconds.clamp(1, 1 << 30);
    if (elapsed < 0 || elapsed >= pulseMicros) return .4;
    final raw = elapsed / pulseMicros;
    final eased = Curves.easeInOut.transform(raw);
    return .4 + .6 * math.sin(math.pi * eased);
  }
}

class _WaitingDot extends StatelessWidget {
  const _WaitingDot({
    required this.color,
    required this.size,
    required this.opacity,
  });

  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: opacity,
    child: Transform.scale(
      scale: .6 + .4 * ((opacity - .4) / .6),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: color,
        ),
      ),
    ),
  );
}
