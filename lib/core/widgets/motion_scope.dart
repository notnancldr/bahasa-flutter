import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// A decorative loop is active only while its render box is visible.
class MotionLoop extends StatefulWidget {
  const MotionLoop({
    super.key,
    required this.enabled,
    required this.duration,
    required this.builder,
    this.reverse = false,
    this.child,
  });
  final bool enabled, reverse;
  final Duration duration;
  final Widget? child;
  final ValueWidgetBuilder<double> builder;
  @override
  State<MotionLoop> createState() => _MotionLoopState();
}

class _MotionLoopState extends State<MotionLoop>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this);
  late final AppLifecycleListener _life;
  ScrollPosition? _scroll;
  bool _scheduled = false, _allowed = false, _visible = false;
  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onStateChange: (_) => _sync());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pos = Scrollable.maybeOf(context)?.position;
    if (_scroll != pos) {
      _scroll?.removeListener(_measure);
      _scroll = pos?..addListener(_measure);
    }
    _allowed =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    _sync();
    _measure();
  }

  @override
  void didUpdateWidget(MotionLoop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration ||
        widget.reverse != oldWidget.reverse) {
      _clock.stop();
    }
    _sync();
    _measure();
  }

  void _measure() {
    if (_scheduled || !mounted) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) return;
      final viewport = RenderAbstractViewport.maybeOf(box);
      _visible =
          viewport == null ||
          MatrixUtils.transformRect(
            box.getTransformTo(viewport),
            box.paintBounds,
          ).overlaps(viewport.paintBounds);
      _sync();
    });
  }

  void _sync() {
    if (!mounted) return;
    final life = WidgetsBinding.instance.lifecycleState;
    if (widget.enabled &&
        _allowed &&
        _visible &&
        (life == null || life == AppLifecycleState.resumed)) {
      if (!_clock.isAnimating) {
        _clock.repeat(period: widget.duration, reverse: widget.reverse);
      }
    } else {
      _clock.stop();
      if (_clock.value != 0) _clock.value = 0;
    }
  }

  @override
  void dispose() {
    _life.dispose();
    _scroll?.removeListener(_measure);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _clock,
      child: widget.child,
      builder: (context, child) => widget.builder(context, _clock.value, child),
    ),
  );
}

/// Discard the animation immediately when reduced motion is enabled.
class MotionOnce extends StatefulWidget {
  const MotionOnce({
    super.key,
    required this.duration,
    required this.builder,
    this.child,
    this.curve = Curves.linear,
  });
  final Duration duration;
  final Curve curve;
  final Widget? child;
  final ValueWidgetBuilder<double> builder;
  @override
  State<MotionOnce> createState() => _MotionOnceState();
}

class _MotionOnceState extends State<MotionOnce>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled ||
        !(ModalRoute.isCurrentOf(context) ?? true);
    if (reduced) {
      _clock.stop(canceled: false);
      _clock.value = 1;
      _started = true;
    } else if (!_started) {
      _clock.forward();
      _started = true;
    }
  }

  @override
  void didUpdateWidget(MotionOnce oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _clock.duration = widget.duration;
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _clock,
    child: widget.child,
    builder: (context, child) =>
        widget.builder(context, widget.curve.transform(_clock.value), child),
  );
}
