import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/core/widgets/flame_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../domain/entities/study_session_result.dart';

/// Results and next action after studying flashcards.
class FlashcardCompleteView extends StatelessWidget {
  /// Session result data.
  final StudySessionResult result;

  /// Callback invoked when the user finishes and returns to Deck Details.
  final VoidCallback onFinish;
  final VoidCallback onQuizBatch;
  final VoidCallback? onNextBatch;
  final bool hasMoreCards;

  /// Creates a [FlashcardCompleteView].
  const FlashcardCompleteView({
    super.key,
    required this.result,
    required this.onFinish,
    required this.onQuizBatch,
    required this.onNextBatch,
    required this.hasMoreCards,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);

    Widget stat(String label, String value) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: t.titleMedium,
              ),
            ),
          ],
        ),
      );
    }

    const flame = FlameIcon(streakCount: 1, size: 88);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: MediaQuery.disableAnimationsOf(context)
              ? flame
              : flame.animate().scale(
                  duration: 300.ms,
                  curve: Curves.easeOutBack,
                ),
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            l.flashcard_complete_title,
            textAlign: TextAlign.center,
            style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 16),
        ExcludeSemantics(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final memorized in result.outcomes)
                Icon(
                  Symbols.star,
                  fill: memorized ? 1 : 0,
                  size: 36,
                  color: memorized
                      ? const Color(0xFFFF8700)
                      : c.onSurfaceVariant,
                ),
            ],
          ),
        ),
        const Divider(height: 36),
        stat(
          l.flashcard_complete_memorized_label,
          l.flashcard_complete_cards_value(result.correctCount),
        ),
        stat(
          l.flashcard_complete_not_memorized_label,
          l.flashcard_complete_cards_value(result.wrongCount),
        ),
        stat(
          l.flashcard_complete_active_time_label,
          l.flashcard_complete_active_time_value(
            result.durationMinutes,
            result.durationSeconds,
          ),
        ),
        const SizedBox(height: 24),
        EmbossedButton(
          l.flashcard_continue_quiz(result.totalQuestions),
          leadingIcon: Symbols.quiz,
          onPressed: onQuizBatch,
        ),
        if (hasMoreCards) ...[
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onNextBatch,
            child: Text(l.flashcard_next_batch(result.totalQuestions)),
          ),
        ],
        const SizedBox(height: 8),
        TextButton(
          onPressed: onFinish,
          child: Text(l.flashcard_complete_finish_button),
        ),
      ],
    );
  }
}
