import 'dart:math' as math;

import 'package:bahasa/core/storage/home_tour_preference.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/main_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Kept in the loaded dashboard so a loading indicator is never a target.
class HomeTourButton extends StatefulWidget {
  const HomeTourButton({
    super.key,
    required this.study,
    required this.streak,
    required this.hasDecks,
  });

  final GlobalKey study;
  final GlobalKey streak;
  final bool hasDecks;

  @override
  State<HomeTourButton> createState() => _HomeTourButtonState();
}

class _HomeTourButtonState extends State<HomeTourButton> {
  bool _showing = false;
  bool _checked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_checked &&
        StatefulNavigationShell.maybeOf(context)?.currentIndex == 0) {
      _checked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _autoStart());
    }
  }

  Future<void> _autoStart() async {
    final pending = await HomeTourPreference.isPending();
    if (!mounted || !pending) return;
    final tab = MainScaffold.deckTabOf(context)?.currentContext;
    if (tab == null || !tab.mounted) return;
    // Wait for the shell's entrance transition before measuring screen coordinates.
    final route = ModalRoute.of(tab);
    while (mounted && route?.animation?.isAnimating == true) {
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted ||
        route?.isCurrent != true ||
        StatefulNavigationShell.maybeOf(context)?.currentIndex != 0) {
      return;
    }
    await _start();
  }

  Future<void> _start() async {
    final deck = MainScaffold.deckTabOf(context);
    if (deck == null || _showing) return;
    _showing = true;
    final targets = [widget.study, deck, widget.streak];
    final hasDecks = widget.hasDecks;
    final dismissed = await showDialog<bool>(
      context: context,
      useSafeArea: false,
      requestFocus: true,
      barrierColor: Colors.transparent,
      animationStyle: AnimationStyle.noAnimation,
      builder: (_) => _SpotlightTour(targets: targets, hasDecks: hasDecks),
    );
    _showing = false;
    if (mounted && dismissed == true) _revealStudyAction();
    // Back and Escape dismiss the tour too. A lost target should allow a retry.
    if (dismissed != false) await HomeTourPreference.dismiss();
  }

  void _revealStudyAction() {
    final study = widget.study.currentContext;
    if (study == null || !study.mounted) return;
    final box = study.findRenderObject();
    if (box is RenderBox && box.attached && box.hasSize) {
      Scrollable.maybeOf(study, axis: Axis.vertical)?.position.ensureVisible(
        box,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: WidgetVars.of(context).l.tour_replay,
      onPressed: _start,
      icon: const Icon(Icons.help_outline_rounded),
    );
  }
}

class _SpotlightTour extends StatefulWidget {
  const _SpotlightTour({required this.targets, required this.hasDecks});
  final List<GlobalKey> targets;
  final bool hasDecks;

  @override
  State<_SpotlightTour> createState() => _SpotlightTourState();
}

class _SpotlightTourState extends State<_SpotlightTour> {
  int _index = 0;
  Rect? _target;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Layout changes when the viewport, safe area or text scale changes.
    MediaQuery.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final anchor = widget.targets[_index].currentContext;
    final box = anchor?.findRenderObject();
    if (anchor == null || box is! RenderBox || !box.attached || !box.hasSize) {
      Navigator.pop(context, false);
      return;
    }
    final scroll = Scrollable.maybeOf(anchor, axis: Axis.vertical);
    if (scroll != null) {
      final short = scroll.position.viewportDimension < 400;
      scroll.position.ensureVisible(
        box,
        alignment: _index == 0 ? .9 : (short ? .1 : .28),
      );
    }
    final bounds = box.localToGlobal(Offset.zero) & box.size;
    // The tab already contains padding and sits against two adjacent tabs.
    setState(
      () => _target = _index == 1 ? bounds.deflate(3) : bounds.inflate(5),
    );
  }

  void _next() {
    if (_index + 1 == widget.targets.length) {
      Navigator.pop(context, true);
      return;
    }
    _index++;
    _measure();
  }

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:l, :c, :t) = WidgetVars.of(context);
    final target = _target;
    if (target == null) return const AbsorbPointer(child: SizedBox.expand());

    final (title, hint) = switch (_index) {
      0 when widget.hasDecks => (l.tour_reviewTitle, l.tour_reviewHint),
      0 => (l.tour_startTitle, l.tour_startHint),
      1 => (l.tour_deckTitle, l.tour_deckHint),
      _ => (l.tour_streakTitle, l.tour_streakHint),
    };
    final total = widget.targets.length;
    final last = _index == total - 1;
    final media = MediaQuery.of(context);
    final safe = media.padding
        .deflateRect(Offset.zero & media.size)
        .deflate(12);
    final width = math.min(332.0, safe.width);
    final left = (target.center.dx - width / 2)
        .clamp(safe.left, math.max(safe.left, safe.right - width))
        .toDouble();
    final above = target.top - safe.top;
    final below = safe.bottom - target.bottom;
    final putAbove = above > below;
    const gap = 16.0;
    final space = math.max(above, below) - gap;
    final compact = space < 128;
    final surface = c.brightness == Brightness.dark
        ? c.surfaceContainerHigh
        : c.surfaceContainerLowest;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // An opaque hit area also covers the transparent cutout.
          Listener(
            behavior: HitTestBehavior.opaque,
            child: CustomPaint(painter: _SpotlightPainter(target, c.scrim)),
          ),
          Positioned(
            left: left,
            width: width,
            top: compact
                ? safe.top
                : putAbove
                ? null
                : target.bottom + gap,
            bottom: compact || !putAbove
                ? null
                : media.size.height - target.top + gap,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (!compact)
                  Positioned(
                    left:
                        (target.center.dx - left)
                            .clamp(24.0, math.max(24.0, width - 24))
                            .toDouble() -
                        8,
                    top: putAbove ? null : -7,
                    bottom: putAbove ? -7 : null,
                    child: Transform.rotate(
                      angle: math.pi / 4,
                      child: ColoredBox(
                        color: surface,
                        child: const SizedBox.square(dimension: 16),
                      ),
                    ),
                  ),
                Material(
                  color: surface,
                  borderRadius: BorderRadius.circular(20),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: compact ? safe.height : space,
                    ),
                    child: SingleChildScrollView(
                      key: ValueKey(_index),
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            liveRegion: true,
                            header: true,
                            label:
                                '${l.step(_index + 1, total)}. $title. $hint',
                            excludeSemantics: true,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: t.titleMedium),
                                const SizedBox(height: 4),
                                Text(
                                  hint,
                                  style: t.bodyMedium?.copyWith(
                                    color: c.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            children: [
                              ExcludeSemantics(
                                child: Text(
                                  '${_index + 1}/$total',
                                  style: t.labelLarge,
                                ),
                              ),
                              if (!last)
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    visualDensity: VisualDensity.standard,
                                    foregroundColor: c.onSurfaceVariant,
                                  ),
                                  child: Text(l.tour_skip),
                                ),
                              FilledButton(
                                autofocus: true,
                                onPressed: _next,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(64, 48),
                                  visualDensity: VisualDensity.standard,
                                  backgroundColor: c.onSurface,
                                  foregroundColor: c.surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                ),
                                child: Text(last ? l.tour_ok : l.tour_next),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter(this.target, this.scrim);
  final Rect target;
  final Color scrim;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = RRect.fromRectAndRadius(target, const Radius.circular(20));
    final shade = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(outline);
    canvas.drawPath(shade, Paint()..color = scrim.withValues(alpha: .74));
    final border = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final contour = (Path()..addRRect(outline.inflate(3)))
        .computeMetrics()
        .first;
    final marks = Path();
    for (double start = 0; start < contour.length; start += 11) {
      marks.addPath(contour.extractPath(start, start + 5), Offset.zero);
    }
    canvas.drawPath(marks, border);
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      target != old.target || scrim != old.scrim;
}
