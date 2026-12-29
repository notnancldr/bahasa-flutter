import 'package:bahasa/core/widgets/streak_glow.dart';
import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/flame_icon.dart';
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
    final accent = streakCount > 0 ? AppColors.streakDark : c.onSurfaceVariant;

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
                  activeDate: activeDate,
                  child: _StreakFlame(streakCount: streakCount, accent: accent),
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
  const _StreakFlame({required this.streakCount, required this.accent});

  final int streakCount;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final disabled = MediaQuery.disableAnimationsOf(context);
    final theme = Theme.of(context);
    final scale = disabled ? 1.0 : .94;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: scale, end: 1),
      duration: disabled ? Duration.zero : const Duration(milliseconds: 650),
      curve: Curves.easeOutBack,
      builder: (context, value, child) =>
          Transform.scale(scale: value, child: child),
      child: SizedBox(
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
              left: 27,
              top: 67,
              child: _Ember(color: accent, size: 5),
            ),
            Positioned(
              right: 29,
              top: 82,
              child: _Ember(color: accent, size: 4),
            ),
            Positioned(
              left: 49,
              bottom: 58,
              child: _Ember(color: accent, size: 3),
            ),
            Positioned(
              right: 45,
              bottom: 49,
              child: _Ember(color: accent, size: 5),
            ),
            Positioned(
              top: 15,
              child: FlameIcon(streakCount: streakCount, size: 178),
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
      ),
    );
  }
}

class _Ember extends StatelessWidget {
  const _Ember({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color.withValues(alpha: .8),
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(color: color.withValues(alpha: .45), blurRadius: size * 2),
      ],
    ),
    child: SizedBox(width: size, height: size),
  );
}
