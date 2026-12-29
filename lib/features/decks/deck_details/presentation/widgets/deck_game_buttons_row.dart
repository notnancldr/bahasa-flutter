import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/core/widgets/motion_scope.dart';
import 'package:flutter/material.dart';

class DeckGameButtonsRow extends StatelessWidget {
  const DeckGameButtonsRow({
    super.key,
    required this.onPlayQuiz,
    required this.onPlayFlashcard,
    this.quizLocked = false,
    this.showUnlock = false,
    this.lockedHint,
    this.onBypass,
  });

  final VoidCallback? onPlayQuiz, onPlayFlashcard, onBypass;
  final bool quizLocked, showUnlock;
  final String? lockedHint;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:l, :c, :t) = WidgetVars.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EmbossedButton(
          l.deck_details_play_flashcard.replaceAll('\n', ' '),
          leadingIcon: Icons.style_outlined,
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: onPlayFlashcard,
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: quizLocked ? null : onPlayQuiz,
          style: FilledButton.styleFrom(
            backgroundColor: c.surfaceContainerHigh,
            foregroundColor: c.onSurface,
            disabledBackgroundColor: c.surfaceContainerLow,
            disabledForegroundColor: c.onSurfaceVariant,
            minimumSize: const Size(48, 52),
            side: BorderSide(color: c.outlineVariant),
          ),
          icon: showUnlock && !quizLocked
              ? MotionOnce(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  builder: (_, t, child) =>
                      Transform.scale(scale: t, child: child),
                  child: const Icon(Icons.quiz_outlined),
                )
              : Icon(quizLocked ? Icons.lock_outline : Icons.quiz_outlined),
          label: Text(l.deck_details_play_quiz.replaceAll('\n', ' ')),
        ),
        if (quizLocked && lockedHint != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              lockedHint!,
              textAlign: TextAlign.center,
              style: t.labelMedium?.copyWith(color: c.onSurfaceVariant),
            ),
          ),
        if (quizLocked && onBypass != null)
          TextButton(
            onPressed: onBypass,
            child: Text(l.deck_details_quiz_bypass),
          ),
      ],
    );
  }
}
