import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion_scope.dart';

/// A compact fire illustration that only moves while today's streak is active.
class StreakFire extends StatefulWidget {
  const StreakFire({
    super.key,
    required this.activeDate,
    this.height = 178,
    this.sparkles = true,
  });

  final DateTime? activeDate;
  final double height;
  final bool sparkles;

  @override
  State<StreakFire> createState() => _StreakFireState();
}

class _StreakFireState extends State<StreakFire> {
  Timer? _midnightTimer;
  bool _activeToday = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _refresh(rebuild: false);
  }

  @override
  void didUpdateWidget(StreakFire oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeDate != widget.activeDate) _refresh(rebuild: false);
  }

  void _refresh({bool rebuild = true}) {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final wasActive = _activeToday;
    _activeToday = DateUtils.isSameDay(widget.activeDate, now);
    if (_activeToday) {
      _midnightTimer = Timer(
        DateTime(now.year, now.month, now.day + 1).difference(now),
        () => _refresh(),
      );
    }
    if (mounted && rebuild && wasActive != _activeToday) setState(() {});
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = _activeToday;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return MotionLoop(
      enabled: today && widget.sparkles && !reduced,
      reverse: true,
      duration: const Duration(milliseconds: 2400),
      builder: (context, phase, _) => CustomPaint(
        size: Size(widget.height * .73, widget.height),
        painter: StreakFirePainter(
          active: today,
          phase: phase,
          sparks: today && widget.sparkles && !reduced,
        ),
      ),
    );
  }
}

@immutable
class StreakFirePainter extends CustomPainter {
  const StreakFirePainter({
    required this.active,
    required this.phase,
    required this.sparks,
  });

  final bool active;
  final double phase;
  final bool sparks;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final colors = active
        ? const [Color(0xffff7a13), Color(0xffffc02d), Color(0xffffef8a)]
        : const [Color(0xff6d737d), Color(0xff969ba2), Color(0xffc2c5ca)];

    for (var layer = 0; layer < colors.length; layer++) {
      canvas.drawPath(_flamePath(size, layer), Paint()..color = colors[layer]);
    }

    if (sparks) _paintSparks(canvas, size);
  }

  Path _flamePath(Size size, int layer) {
    final top = .04 + layer * .15;
    final bottom = .96;
    final center = size.width * (.5 + (layer == 0 ? -.03 : .01));
    final maxRadius = size.width * (.46 - layer * .105);
    final frequency = 1.0 + layer * .17;
    final phaseShift = layer * 1.65;
    final left = <Offset>[];
    final right = <Offset>[];

    for (var i = 0; i <= 20; i++) {
      final p = i / 20;
      final y = size.height * (top + (bottom - top) * p);
      final profile = math.pow(math.sin(math.pi * p / 2), .72).toDouble();
      final radius = maxRadius * profile * (1 - .22 * p);
      final wave = active
          ? math.sin(phase * math.pi * 2 * frequency + p * 7 + phaseShift) *
                size.width *
                .038 *
                math.sin(math.pi * p)
          : 0.0;
      final drift = active
          ? math.cos(phase * math.pi * 2 + p * 5 + phaseShift) *
                size.width *
                .018 *
                math.sin(math.pi * p)
          : 0.0;
      left.add(Offset(center - radius + wave + drift, y));
      right.add(Offset(center + radius + wave + drift, y));
    }

    final path = Path()..moveTo(left.first.dx, left.first.dy);
    for (var i = 1; i < left.length; i++) {
      path.lineTo(left[i].dx, left[i].dy);
    }
    for (var i = right.length - 1; i >= 0; i--) {
      path.lineTo(right[i].dx, right[i].dy);
    }
    return path..close();
  }

  void _paintSparks(Canvas canvas, Size size) {
    for (var i = 0; i < 5; i++) {
      final travel = (phase + i / 5) % 1;
      final alpha = math.sin(math.pi * travel).clamp(0.0, 1.0).toDouble();
      if (alpha < .03) continue;
      final x =
          size.width * (.18 + i * .16) +
          math.sin((phase + i * .2) * math.pi * 2) * size.width * .04;
      final y = size.height * (.74 - travel * .4);
      final paint = Paint()
        ..color = const Color(0xffffc24b).withValues(alpha: alpha * .9);
      canvas.drawCircle(Offset(x, y), 1.5 + 1.2 * alpha, paint);
    }
  }

  @override
  bool shouldRepaint(covariant StreakFirePainter oldDelegate) =>
      oldDelegate.active != active ||
      oldDelegate.phase != phase ||
      oldDelegate.sparks != sparks;
}
