import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion_scope.dart';

/// One-shot decorative star burst for a confirmed correct answer.
class StarBurst extends StatelessWidget {
  const StarBurst({super.key, this.color = const Color(0xffffb52e)});

  final Color color;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.expand();
    }
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: MotionOnce(
            duration: const Duration(milliseconds: 420),
            curve: Curves.linear,
            builder: (context, progress, child) => CustomPaint(
              painter: StarBurstPainter(progress: progress, color: color),
              child: child,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

@immutable
class StarBurstPainter extends CustomPainter {
  const StarBurstPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || progress >= 1) return;
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) * .35;
    for (var i = 0; i < 6; i++) {
      final angle = -math.pi / 2 + i * math.pi / 3;
      final distance =
          radius * (.12 + .88 * Curves.easeOutCubic.transform(progress));
      final starSize =
          (3.5 + 2.5 * math.sin(math.pi * progress)) * (i.isEven ? 1 : .78);
      final fade = (1 - progress).clamp(0.0, 1.0).toDouble();
      final position =
          center +
          Offset(math.cos(angle) * distance, math.sin(angle) * distance);
      final path = _starPath(starSize);
      canvas.save();
      canvas.translate(position.dx, position.dy);
      canvas.rotate(angle + progress * math.pi * .7);
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: fade));
      canvas.restore();
    }
  }

  Path _starPath(double radius) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? radius : radius * .42;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant StarBurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
