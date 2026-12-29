import 'package:bahasa/core/widgets/motion_scope.dart';
import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Row of two pill buttons on the Deck Details page to launch the Quiz game
/// or the Flash Card game.
class DeckGameButtonsRow extends StatelessWidget {
  /// Callback invoked when the user taps "Mainkan Quiz".
  final VoidCallback? onPlayQuiz;

  /// Callback invoked when the user taps "Mainkan Flash Card".
  final VoidCallback? onPlayFlashcard;
  final bool quizLocked;
  final bool showUnlock;
  final String? lockedHint;
  final VoidCallback? onBypass;

  /// Creates a [DeckGameButtonsRow].
  const DeckGameButtonsRow({
    super.key,
    required this.onPlayQuiz,
    required this.onPlayFlashcard,
    this.quizLocked = false,
    this.showUnlock = false,
    this.lockedHint,
    this.onBypass,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:l, :c, :t) = WidgetVars.of(context);

    if (quizLocked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GamePillButton(
            label: l.deck_details_play_flashcard,
            backgroundColor: AppColors.secondary,
            iconBadgeColor: const Color(0xFFF9B277),
            iconColor: AppColors.mainText,
            icon: Symbols.style,
            fillIcon: false,
            onPressed: onPlayFlashcard,
          ),
          const SizedBox(height: 10),
          _GamePillButton(
            label: l.deck_details_play_quiz,
            backgroundColor: c.surfaceContainerHighest,
            iconBadgeColor: c.surfaceContainerLow,
            iconColor: c.onSurfaceVariant,
            icon: Symbols.lock,
            fillIcon: true,
            onPressed: null,
          ),
          if (lockedHint != null)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                lockedHint!,
                textAlign: TextAlign.center,
                style: t.labelMedium?.copyWith(color: c.onSurfaceVariant),
              ),
            ),
          if (onBypass != null)
            Align(
              alignment: Alignment.center,
              child: TextButton(
                onPressed: onBypass,
                child: Text(l.deck_details_quiz_bypass),
              ),
            ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: _GamePillButton(
            label: l.deck_details_play_quiz,
            backgroundColor: AppColors.success,
            iconBadgeColor: const Color(0xFFD9EED6),
            iconColor: AppColors.mainText,
            icon: Symbols.play_arrow,
            showUnlock: showUnlock,
            fillIcon: true,
            onPressed: onPlayQuiz,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _GamePillButton(
            label: l.deck_details_play_flashcard,
            backgroundColor: AppColors.secondary,
            iconBadgeColor: const Color(0xFFF9B277),
            iconColor: AppColors.mainText,
            icon: Symbols.style,
            fillIcon: false,
            onPressed: onPlayFlashcard,
          ),
        ),
      ],
    );
  }
}

class _GamePillButton extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color iconBadgeColor;
  final Color iconColor;
  final IconData icon;
  final bool fillIcon, showUnlock;
  final VoidCallback? onPressed;

  const _GamePillButton({
    required this.label,
    required this.backgroundColor,
    required this.iconBadgeColor,
    required this.iconColor,
    required this.icon,
    required this.fillIcon,
    this.showUnlock = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t) = WidgetVars.of(context);

    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: AppColors.mainText,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBadgeColor,
              shape: BoxShape.circle,
            ),
            child: showUnlock
                ? MotionOnce(
                    duration: const Duration(milliseconds: 200),
                    builder: (_, t, child) {
                      final lock = 1 - Curves.easeInCubic.transform(t);
                      final play = Curves.easeOutCubic.transform(
                        (t / .9).clamp(0.0, 1.0),
                      );
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          if (t < 1)
                            ExcludeSemantics(
                              child: Opacity(
                                opacity: lock,
                                child: Transform.scale(
                                  scale: .65 + .35 * lock,
                                  child: Icon(
                                    Symbols.lock,
                                    size: 18,
                                    color: iconColor,
                                  ),
                                ),
                              ),
                            ),
                          Opacity(opacity: play, child: child),
                        ],
                      );
                    },
                    child: Icon(
                      icon,
                      size: 18,
                      fill: 1,
                      weight: 700,
                      color: iconColor,
                    ),
                  )
                : Icon(
                    icon,
                    size: 18,
                    fill: fillIcon ? 1 : 0,
                    weight: 700,
                    color: iconColor,
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                height: 1.2,
                color: AppColors.mainText,
              ),
            ),
          ),
          const Icon(
            Symbols.chevron_right,
            size: 18,
            weight: 700,
            color: AppColors.mainText,
          ),
        ],
      ),
    );
  }
}
