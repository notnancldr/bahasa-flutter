import 'package:bahasa/core/widgets/basa_app_logo.dart';
import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// The router can resolve the first page while the cards unfold.
class BasaSplash extends StatefulWidget {
  const BasaSplash({super.key, required this.child});

  final Widget child;

  @override
  State<BasaSplash> createState() => _BasaSplashState();
}

class _BasaSplashState extends State<BasaSplash>
    with SingleTickerProviderStateMixin {
  late final _intro =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 740),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) setState(() {});
      });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
    } else if (_intro.isDismissed) {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visible = !_intro.isCompleted;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: visible,
          child: ExcludeFocus(excluding: visible, child: widget.child),
        ),
        if (visible)
          FadeTransition(
            opacity: _intro
                .drive(CurveTween(curve: const Interval(.76, 1)))
                .drive(Tween(begin: 1.0, end: 0.0)),
            child: ColoredBox(
              color: theme.colorScheme.surface,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BasaCardMark(animation: _intro),
                      const SizedBox(height: 18),
                      Text(
                        AppLocalizations.of(context)!.appTitle,
                        style: theme.textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The same stack of flashcards settles behind the logo on the welcome page.
class BasaCardMark extends StatelessWidget {
  const BasaCardMark({
    super.key,
    this.animation = const AlwaysStoppedAnimation(1),
  });

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final (turn, color) in [(-.044, c.secondary), (.044, c.primary)])
            RotationTransition(
              turns: Tween(begin: 0.0, end: turn).animate(
                animation.drive(
                  CurveTween(
                    curve: const Interval(.08, .68, curve: Curves.easeOutCubic),
                  ),
                ),
              ),
              alignment: Alignment.bottomCenter,
              child: Container(
                width: 88,
                height: 96,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          const BasaAppLogo(size: 96, borderRadius: 22),
        ],
      ),
    );
  }
}
