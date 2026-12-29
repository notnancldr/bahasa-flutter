import 'package:bahasa/core/widgets/streak_glow.dart';
import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/streak_fire.dart';
import 'package:flutter/material.dart';

class StreakSection extends StatelessWidget {
  const StreakSection({
    super.key,
    required this.streakCount,
    this.activeDate,
    this.onTap,
  });

  final int streakCount;
  final DateTime? activeDate;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);
    final activeToday =
        streakCount > 0 && DateUtils.isSameDay(activeDate, DateTime.now());
    final fireDate = activeToday ? activeDate : null;
    final accent = activeToday ? AppColors.streakDark : c.onSurfaceVariant;

    return Semantics(
      button: onTap != null,
      label: '${l.home_streakDays(streakCount)}. ${l.home_viewHistory}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            child: Column(
              children: [
                StreakGlow(
                  activeDate: fireDate,
                  child: _StreakFlame(
                    streakCount: streakCount,
                    activeDate: fireDate,
                    accent: accent,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l.home_streakDays(streakCount),
                  textAlign: TextAlign.center,
                  style: t.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.4,
                    color: c.onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: accent.withValues(alpha: .42)),
                    color: accent.withValues(alpha: .08),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 9,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            l.home_viewHistory,
                            style: t.labelLarge?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: accent,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StreakFlame extends StatelessWidget {
  const _StreakFlame({
    required this.streakCount,
    required this.activeDate,
    required this.accent,
  });

  final int streakCount;
  final DateTime? activeDate;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 240,
      height: 236,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 218,
            height: 218,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: accent.withValues(alpha: .24),
                width: 8,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: .10),
                  blurRadius: 32,
                  spreadRadius: 5,
                ),
              ],
            ),
          ),
          Container(
            width: 184,
            height: 184,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  accent.withValues(alpha: .18),
                  accent.withValues(alpha: .04),
                  theme.colorScheme.surface.withValues(alpha: 0),
                ],
                stops: const [0, .62, 1],
              ),
              border: Border.all(
                color: accent.withValues(alpha: .18),
                width: 1,
              ),
            ),
          ),
          Positioned(
            top: 15,
            child: StreakFire(activeDate: activeDate, height: 178),
          ),
          Positioned(
            top: 124,
            child: Text(
              '$streakCount',
              style: theme.textTheme.displaySmall?.copyWith(
                fontSize: 48,
                height: 1,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                shadows: [
                  Shadow(
                    color: Colors.black.withValues(alpha: .35),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
