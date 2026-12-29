import 'dart:math' as math;

import 'package:bahasa/core/widgets/streak_fire.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Brief, dismissible overlay for the first real study activity of today.
class StreakIgnitionOverlay extends StatefulWidget {
  const StreakIgnitionOverlay({
    super.key,
    required this.oldCount,
    required this.newCount,
    required this.semanticLabel,
    required this.onComplete,
  });

  final int oldCount;
  final int newCount;
  final String semanticLabel;
  final VoidCallback onComplete;

  @override
  State<StreakIgnitionOverlay> createState() => _StreakIgnitionOverlayState();
}

class _StreakIgnitionOverlayState extends State<StreakIgnitionOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1120),
        )
        ..addStatusListener(_onStatus)
        ..addListener(_onTick);
  late final AppLifecycleListener _lifecycle;
  bool _started = false;
  bool _impactSent = false;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled ||
        !(ModalRoute.isCurrentOf(context) ?? true);
    if (disabled) {
      _impactSent = true;
      _controller.stop(canceled: false);
      _controller.value = 1;
      _complete();
    } else if (!_started) {
      _started = true;
      _controller.forward();
    }
  }

  void _onLifecycle(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _skip();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _complete();
  }

  void _onTick() {
    if (_impactSent || _controller.value < .39) return;
    _impactSent = true;
    if (mounted && !MediaQuery.disableAnimationsOf(context)) {
      HapticFeedback.heavyImpact();
    }
  }

  void _complete() {
    if (_completed) return;
    _completed = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onComplete();
    });
  }

  void _skip() {
    if (_completed) return;
    _impactSent = true;
    _controller.value = 1;
    _complete();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _controller.removeStatusListener(_onStatus);
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skip,
      child: Semantics(
        liveRegion: true,
        label: widget.semanticLabel,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final value = _controller.value;
            final fadeIn = Curves.easeOutCubic.transform(
              (value / .14).clamp(0.0, 1.0).toDouble(),
            );
            final fadeOut = Curves.easeInCubic.transform(
              ((value - .78) / .22).clamp(0.0, 1.0).toDouble(),
            );
            final dim = .42 * fadeIn * (1 - fadeOut);
            final zoom = Curves.easeOutBack.transform(
              ((value - .08) / .34).clamp(0.0, 1.0).toDouble(),
            );
            final shock = ((value - .34) / .38).clamp(0.0, 1.0).toDouble();
            final showNewCount = value >= .56;
            return Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: Colors.black.withValues(alpha: dim)),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RepaintBoundary(
                        child: SizedBox.square(
                          dimension: 208,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (value >= .34 && value <= .82)
                                CustomPaint(
                                  size: const Size.square(208),
                                  painter: IgnitionShockwavePainter(
                                    progress: shock,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                  ),
                                ),
                              Transform.scale(
                                scale: .76 + .58 * zoom,
                                child: CustomPaint(
                                  size: const Size(152, 190),
                                  painter: StreakFirePainter(
                                    active: true,
                                    phase: value,
                                    sparks:
                                        value < .78 &&
                                        !MediaQuery.disableAnimationsOf(
                                          context,
                                        ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: .72, end: 1).animate(
                              CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutBack,
                              ),
                            ),
                            child: child,
                          ),
                        ),
                        child: Text(
                          '${showNewCount ? widget.newCount : widget.oldCount}',
                          key: ValueKey(showNewCount),
                          style: Theme.of(context).textTheme.displayMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                shadows: const [
                                  Shadow(color: Colors.black54, blurRadius: 10),
                                ],
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

@immutable
class IgnitionShockwavePainter extends CustomPainter {
  const IgnitionShockwavePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final t = Curves.easeOutCubic.transform(
      progress.clamp(0.0, 1.0).toDouble(),
    );
    final maxRadius = math.min(size.width, size.height) * .48;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * (1 - t) + 1
      ..color = color.withValues(alpha: (1 - t).clamp(0.0, 1.0));
    canvas.drawCircle(center, maxRadius * t, paint);
  }

  @override
  bool shouldRepaint(covariant IgnitionShockwavePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
