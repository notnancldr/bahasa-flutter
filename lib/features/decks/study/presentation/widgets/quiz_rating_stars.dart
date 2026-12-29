import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Reveals the earned summary stars as one short, synchronized celebration.
class QuizRatingStars extends StatefulWidget {
  const QuizRatingStars({
    super.key,
    required this.count,
    required this.semanticLabel,
  });

  final int count;
  final String semanticLabel;

  static int starsForAccuracy(int correct, int total) {
    if (total <= 0 || correct <= 0) return 0;
    final accuracy = correct / total;
    if (accuracy >= .9) return 3;
    if (accuracy >= .7) return 2;
    return 1;
  }

  @override
  State<QuizRatingStars> createState() => _QuizRatingStarsState();
}

class _QuizRatingStarsState extends State<QuizRatingStars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duration,
  )..addListener(_onTick);
  bool _started = false;
  bool _reduced = false;
  int _hapticIndex = 0;

  int get _starCount => widget.count.clamp(0, 3);

  Duration get _duration => Duration(
    milliseconds: _starCount <= 0 ? 1 : 320 + (_starCount - 1) * 220,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    _reduced = reduced;
    if (reduced) {
      _controller.stop(canceled: false);
      _controller.value = 1;
      _hapticIndex = _starCount;
      _started = true;
    } else if (!_started && widget.count > 0) {
      _controller.duration = _duration;
      _controller.forward();
      _started = true;
    }
  }

  @override
  void didUpdateWidget(QuizRatingStars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count == widget.count) return;
    _controller.duration = _duration;
    _controller.stop(canceled: false);
    _controller.value = 0;
    _hapticIndex = 0;
    _started = false;
    if (_reduced || widget.count <= 0) {
      _controller.value = 1;
      _hapticIndex = widget.count;
      _started = true;
    } else {
      _controller.forward();
      _started = true;
    }
  }

  void _onTick() {
    if (_reduced || _starCount <= 0) return;
    final elapsed = _controller.value * _duration.inMilliseconds;
    while (_hapticIndex < _starCount && elapsed >= _hapticIndex * 220) {
      HapticFeedback.selectionClick();
      _hapticIndex++;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = _starCount;
    if (count == 0) return const SizedBox.shrink();
    return Semantics(
      label: widget.semanticLabel,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < count; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final totalMs = _duration.inMilliseconds.toDouble();
                    final startMs = i * 220.0;
                    final raw = ((_controller.value * totalMs - startMs) / 320)
                        .clamp(0.0, 1.0)
                        .toDouble();
                    final eased = Curves.easeOutBack.transform(raw);
                    return Opacity(
                      opacity: raw,
                      child: Transform.scale(
                        scale: .52 + .48 * eased,
                        child: CustomPaint(
                          size: const Size.square(38),
                          painter: _RatingStarPainter(
                            progress: raw,
                            color: Theme.of(context).colorScheme.tertiary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RatingStarPainter extends CustomPainter {
  const _RatingStarPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = (i.isEven ? size.width * .46 : size.width * .2);
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);

    if (progress > .55) {
      final sweep = ((progress - .55) / .45).clamp(0.0, 1.0).toDouble();
      canvas.save();
      canvas.clipPath(path);
      final left = size.width * (-.5 + sweep * 1.6);
      canvas.drawRect(
        Rect.fromLTWH(left, 0, size.width * .28, size.height),
        Paint()
          ..shader = LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: .72),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(Offset.zero & size),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _RatingStarPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
