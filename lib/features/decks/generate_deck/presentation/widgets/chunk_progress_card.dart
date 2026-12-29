import 'package:flutter/material.dart';
import 'package:bahasa/core/widgets/motion_scope.dart';

import '../bloc/generate_deck_state.dart';

class GenerationCount extends StatelessWidget {
  const GenerationCount({
    super.key,
    required this.count,
    required this.builder,
    this.instant = false,
    this.fromZero = false,
  });
  final int count;
  final bool instant, fromZero;
  final Widget Function(int) builder;
  @override
  Widget build(BuildContext context) {
    if (instant || MediaQuery.disableAnimationsOf(context)) {
      return builder(count);
    }
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: fromZero ? 300 : 260),
      curve: Curves.easeOutCubic,
      tween: Tween(
        begin: fromZero ? 0 : count.toDouble(),
        end: count.toDouble(),
      ),
      builder: (_, value, _) => builder(value.round()),
    );
  }
}

class ModelLabel extends StatelessWidget {
  const ModelLabel(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) {
    final label = Text(
      id,
      key: ValueKey(id),
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelMedium,
    );
    if (MediaQuery.disableAnimationsOf(context)) return label;
    return ClipRect(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final incoming = child.key == label.key;
          return ExcludeSemantics(
            excluding: !incoming,
            child: FadeTransition(
              opacity: animation,
              child: AnimatedBuilder(
                animation: animation,
                child: child,
                builder: (_, child) => Transform.translate(
                  offset: Offset(
                    0,
                    (incoming ? 6 : -6) * (1 - animation.value),
                  ),
                  child: child,
                ),
              ),
            ),
          );
        },
        child: label,
      ),
    );
  }
}

class ChunkProgressCard extends StatefulWidget {
  const ChunkProgressCard({
    super.key,
    required this.state,
    required this.child,
    this.compact = false,
  });
  final GenerateDeckInProgressState? state;
  final Widget child;
  final bool compact;
  @override
  State<ChunkProgressCard> createState() => _ChunkProgressCardState();
}

class _ChunkProgressCardState extends State<ChunkProgressCard>
    with SingleTickerProviderStateMixin {
  late final commit =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 300),
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed && mounted) setState(() {});
      });
  bool reduced = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduced =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled ||
        !(ModalRoute.isCurrentOf(context) ?? true);
    if (reduced) commit.stop();
  }

  @override
  void didUpdateWidget(ChunkProgressCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final state = widget.state;
    if (!reduced &&
        state != null &&
        oldWidget.state?.jobId == state.jobId &&
        state.commit > (oldWidget.state?.commit ?? 0)) {
      commit.forward(from: 0);
    }
  }

  @override
  void dispose() {
    commit.dispose();
    super.dispose();
  }

  Widget _sweep(double phase, Color color) {
    final t = Curves.easeInOutCubic.transform(phase.clamp(0.0, 1.0));
    return FractionallySizedBox(
      widthFactor: .45,
      child: FractionalTranslation(
        translation: Offset((t - .5) * 3.5, 0),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: const Alignment(-1, -.2),
              end: const Alignment(1, .2),
              colors: [
                color.withValues(alpha: 0),
                color.withValues(alpha: .12),
                color.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    if (state == null) return widget.child;
    final colors = Theme.of(context).colorScheme;
    return Stack(
      children: [
        if (widget.compact)
          widget.child
        else
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: colors.primaryContainer.withValues(alpha: .38),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state.activeModel case final id?) ...[
                  ModelLabel(id),
                  const SizedBox(height: 4),
                ],
                widget.child,
              ],
            ),
          ),
        if (!reduced)
          Positioned.fill(
            child: IgnorePointer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(widget.compact ? 20 : 16),
                child: commit.isAnimating
                    ? AnimatedBuilder(
                        animation: commit,
                        builder: (_, _) => _sweep(commit.value, Colors.green),
                      )
                    : MotionLoop(
                        enabled: state.collectedCards < state.totalCards,
                        duration: const Duration(milliseconds: 650),
                        builder: (_, t, _) =>
                            _sweep(t * 650 / 350, colors.primary),
                      ),
              ),
            ),
          ),
      ],
    );
  }
}
