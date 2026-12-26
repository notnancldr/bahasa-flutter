import 'package:bahasa/core/router/app_routes.dart';
import 'package:bahasa/core/widgets/circle_back_button.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/core/widgets/step_progress_header.dart';
import 'package:bahasa/features/decks/decks_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/flashcard_bloc.dart';
import '../bloc/flashcard_event.dart';
import '../bloc/flashcard_state.dart';
import '../widgets/flashcard_assessment_row.dart';
import '../widgets/flashcard_card_view.dart';
import '../widgets/flashcard_complete_view.dart';

/// Full-screen Flashcard study session page.
class FlashcardPage extends StatelessWidget {
  /// Target deck identifier.
  final String deckId;

  /// Optional [FlashcardBloc] override for testing.
  final FlashcardBloc? bloc;

  /// Creates a [FlashcardPage].
  const FlashcardPage({super.key, required this.deckId, this.bloc});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<FlashcardBloc>(
      create: (_) =>
          (bloc ?? DecksDependencies.createFlashcardBloc())
            ..add(StartFlashcardSessionEvent(deckId)),
      child: _FlashcardSessionView(deckId: deckId),
    );
  }
}

class _FlashcardSessionView extends StatelessWidget {
  final String deckId;

  const _FlashcardSessionView({required this.deckId});

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);

    void exitSession() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.deck);
      }
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: BlocBuilder<FlashcardBloc, FlashcardState>(
              builder: (context, state) {
                final bloc = context.read<FlashcardBloc>();
                void flip() => bloc.add(const FlipFlashcardEvent());
                void answer(bool memorized) =>
                    bloc.add(AnswerFlashcardEvent(isMemorized: memorized));

                return SingleChildScrollView(
                  key: ValueKey(
                    state is FlashcardInProgress ? state.currentIndex : -1,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: switch (state) {
                    FlashcardLoading() => const CircularProgressIndicator(),
                    FlashcardError() => Column(
                      children: [
                        CircleBackButton(onPressed: exitSession),
                        const SizedBox(height: 12),
                        Text(
                          l.flashcard_loadError,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () =>
                              bloc.add(StartFlashcardSessionEvent(deckId)),
                          child: Text(l.tryAgain),
                        ),
                      ],
                    ),
                    FlashcardCompleted(:final result) => FlashcardCompleteView(
                      result: result,
                      onFinish: exitSession,
                    ),
                    FlashcardInProgress(
                      :final currentCard,
                      :final currentIndex,
                      :final totalCards,
                      :final isFlipped,
                    ) =>
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          StepProgressHeader(
                            current: currentIndex,
                            total: totalCards,
                            title: l.flashcard_title,
                            stepLabel: l.flashcard_card_progress(
                              currentIndex + 1,
                              totalCards,
                            ),
                            onBack: exitSession,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            isFlipped
                                ? l.flashcard_assess
                                : l.flashcard_instruction,
                            textAlign: TextAlign.center,
                            style: t.bodyMedium?.copyWith(
                              color: c.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          FlashcardCardView(
                            card: currentCard,
                            isFlipped: isFlipped,
                            onFlip: flip,
                          ),
                          const SizedBox(height: 20),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 76),
                            child: Center(
                              child: isFlipped
                                  ? FlashcardAssessmentRow(
                                      onNotMemorized: () => answer(false),
                                      onMemorized: () => answer(true),
                                    )
                                  : EmbossedButton(
                                      l.flashcard_flip_button,
                                      onPressed: flip,
                                    ),
                            ),
                          ),
                        ],
                      ),
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
