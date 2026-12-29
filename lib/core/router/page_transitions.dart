import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

CustomTransitionPage<T> buildSlideTransitionPage<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
  Offset begin = const Offset(1.0, 0.0), // Default: slide in from right
  Offset end = Offset.zero,
  Curve curve = Curves.easeOutCubic,
  Duration transitionDuration = const Duration(milliseconds: 300),
  Duration reverseTransitionDuration = const Duration(milliseconds: 220),
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: reduceMotion ? Duration.zero : transitionDuration,
    reverseTransitionDuration: reduceMotion
        ? Duration.zero
        : reverseTransitionDuration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (reduceMotion) return child;
      final tween = Tween(
        begin: begin,
        end: end,
      ).chain(CurveTween(curve: curve));
      return FadeTransition(
        opacity: animation,
        child: SlideTransition(position: animation.drive(tween), child: child),
      );
    },
  );
}
