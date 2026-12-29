import 'package:flutter/material.dart';
import 'package:bahasa/core/widgets/motion_scope.dart';
import 'package:bahasa/core/widgets/answer_feedback.dart';

class ConnectionButton extends StatefulWidget {
  const ConnectionButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.checking,
    this.rejected,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool checking;
  final int? rejected;
  @override
  State<ConnectionButton> createState() => _ConnectionButtonState();
}

class _ConnectionButtonState extends State<ConnectionButton> {
  final states = WidgetStatesController();
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    states.addListener(_syncPress);
  }

  void _syncPress() {
    // FilledButton also updates its disabled state during build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pressed = states.value.contains(WidgetState.pressed);
      if (pressed != _pressed) setState(() => _pressed = pressed);
    });
  }

  @override
  void dispose() {
    states.removeListener(_syncPress);
    states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final button = FilledButton(
      key: const ValueKey('connect-provider'),
      statesController: states,
      onPressed: widget.onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: 21,
              child: widget.checking
                  ? MotionLoop(
                      enabled: true,
                      reverse: true,
                      duration: const Duration(milliseconds: 320),
                      child: Icon(
                        Icons.circle_outlined,
                        size: 21,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      builder: (_, t, child) {
                        final v = Curves.easeInOutSine.transform(t);
                        return Opacity(
                          opacity: reduced ? 1 : .45 + .55 * v,
                          child: Transform.scale(
                            scale: reduced ? 1 : .94 + .06 * v,
                            child: child,
                          ),
                        );
                      },
                    )
                  : null,
            ),
            const SizedBox(width: 8),
            Flexible(child: Text(widget.label, textAlign: TextAlign.center)),
            const SizedBox(width: 29),
          ],
        ),
      ),
    );
    final press = AnimatedScale(
      duration: reduced ? Duration.zero : const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      scale: !reduced && _pressed ? .96 : 1,
      child: button,
    );
    if (widget.rejected == null) return press;
    return AnswerFeedback(
      key: ValueKey(widget.rejected),
      success: false,
      child: press,
    );
  }
}

class ConnectedFrame extends StatelessWidget {
  const ConnectedFrame({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => AnswerFeedback(
    success: true,
    borderOnly: true,
    child: Row(
      children: [
        Expanded(child: child),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: IgnorePointer(
            child: MotionOnce(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              builder: (_, t, child) => Transform.scale(scale: t, child: child),
              child: const Icon(
                Icons.check_circle,
                color: Color(0xff43985b),
                size: 23,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
