import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/core/widgets/flame_icon.dart';
import 'package:bahasa/core/widgets/motion_reveal.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../domain/entities/study_session_result.dart';
import 'quiz_rating_stars.dart';

/// Completion summary view (`Latihan Selesai`) displayed at the end of a
/// Quiz session, matching `quiz_complete.png`.
class QuizCompleteView extends StatelessWidget {
  /// Session result data.
  final StudySessionResult result;

  /// Callback invoked when the user finishes and returns to Deck Details.
  final VoidCallback onFinish;

  /// Creates a [QuizCompleteView].
  const QuizCompleteView({
    super.key,
    required this.result,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),

          // Flame icon & title
          Center(
            child: const MotionReveal(
              startScale: .72,
              duration: Duration(milliseconds: 400),
              curve: Curves.easeOutBack,
              child: FlameIcon(streakCount: 1, size: 150),
            ),
          ),
          const SizedBox(height: 20),
          MotionReveal(
            delay: const Duration(milliseconds: 150),
            offsetY: 12,
            child: Text(
              l.flashcard_complete_title,
              textAlign: TextAlign.center,
              style: t.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
                fontSize: 26,
                color: c.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: QuizRatingStars(
              count: QuizRatingStars.starsForAccuracy(
                result.correctCount,
                result.totalQuestions,
              ),
              semanticLabel: l.quiz_complete_correct_label,
            ),
          ),
          const SizedBox(height: 28),

          // 5-column grid of rounded star icons
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: result.outcomes.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              crossAxisSpacing: 10,
              mainAxisSpacing: 14,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (context, index) {
              final isCorrect = result.outcomes[index];
              return MotionReveal(
                delay: Duration(milliseconds: 250 + index * 60),
                startScale: .68,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                child: Center(
                  child: Icon(
                    Symbols.star,
                    fill: 1,
                    size: 46,
                    color: isCorrect
                        ? const Color(0xFFFF6D00)
                        : (Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF37474F)
                              : const Color(0xFFCFD8DC)),
                  ),
                ),
              );
            },
          ),

          const Spacer(flex: 2),

          Divider(color: c.outline, height: 1),
          const SizedBox(height: 16),

          // 2-column summary stats row
          MotionReveal(
            delay: const Duration(milliseconds: 600),
            offsetY: 12,
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.quiz_complete_score_value(
                            result.correctCount,
                            result.totalQuestions,
                          ),
                          style: t.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                            color: c.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l.quiz_complete_correct_label,
                          style: t.labelSmall?.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: c.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  VerticalDivider(color: c.outline, width: 16, thickness: 1),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.flashcard_complete_active_time_value(
                            result.durationMinutes,
                            result.durationSeconds,
                          ),
                          style: t.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                            color: c.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l.flashcard_complete_active_time_label,
                          style: t.labelSmall?.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: c.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          MotionReveal(
            delay: const Duration(milliseconds: 750),
            offsetY: 14,
            child: EmbossedButton(
              l.flashcard_complete_finish_button,
              onPressed: onFinish,
            ),
          ),
        ],
      ),
    );
  }
}
