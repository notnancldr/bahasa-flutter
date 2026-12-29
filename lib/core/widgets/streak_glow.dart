import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'motion_scope.dart';

class StreakGlow extends StatefulWidget {
  const StreakGlow({super.key, required this.activeDate, required this.child});
  final DateTime? activeDate;
  final Widget child;
  @override
  State<StreakGlow> createState() => _StreakGlowState();
}

class _StreakGlowState extends State<StreakGlow> {
  Timer? midnight;
  bool today = false;
  late final AppLifecycleListener life;
  @override
  void initState() {
    super.initState();
    life = AppLifecycleListener(onResume: _refresh);
    _schedule();
  }

  @override
  void didUpdateWidget(StreakGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeDate != oldWidget.activeDate) _schedule();
  }

  void _refresh() {
    if (mounted) setState(_schedule);
  }

  void _schedule() {
    midnight?.cancel();
    final now = DateTime.now();
    today = DateUtils.isSameDay(widget.activeDate, now);
    if (today) {
      midnight = Timer(
        DateTime(now.year, now.month, now.day + 1).difference(now),
        _refresh,
      );
    }
  }

  @override
  void dispose() {
    life.dispose();
    midnight?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MotionLoop(
    enabled: today,
    reverse: true,
    duration: const Duration(milliseconds: 2400),
    builder: (context, t, child) => DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: today
            ? [
                BoxShadow(
                  color: AppColors.streakDark.withValues(
                    alpha: .08 + .14 * Curves.easeInOutSine.transform(t),
                  ),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: child,
    ),
    child: widget.child,
  );
}
