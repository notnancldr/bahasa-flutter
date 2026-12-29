import 'package:bahasa/core/widgets/step_progress_header.dart';
import 'package:bahasa/core/widgets/motion_scope.dart';
import 'package:bahasa/core/widgets/streak_glow.dart';
import 'package:bahasa/core/router/app_routes.dart';
import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/widgets/circle_back_button.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button_colors.dart';
import 'package:bahasa/features/decks/decks_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/flashcard_bloc.dart';
import '../bloc/flashcard_event.dart';
import '../bloc/flashcard_state.dart';

import 'package:bahasa/features/decks/deck_details/presentation/bloc/deck_progress_cubit.dart';
import 'package:bahasa/features/decks/deck_details/presentation/bloc/deck_progress_state.dart';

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
    return MultiBlocProvider(
      providers: [
        BlocProvider<FlashcardBloc>(
          create: (_) =>
              (bloc ?? DecksDependencies.createFlashcardBloc())
                ..add(StartFlashcardSessionEvent(deckId)),
        ),
        BlocProvider<DeckProgressCubit>(
          create: (_) =>
              DecksDependencies.createDeckProgressCubit(deckId)..loadProgress(),
        ),
      ],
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
            child: LayoutBuilder(
              builder: (context, viewport) =>
                  BlocBuilder<FlashcardBloc, FlashcardState>(
                    builder: (context, state) {
                      final bloc = context.read<FlashcardBloc>();
                      final progressState = context
                          .watch<DeckProgressCubit>()
                          .state;
                      final deck = progressState is DeckProgressLoaded
                          ? progressState.progress.deck
                          : null;
                      final streakCount = progressState is DeckProgressLoaded
                          ? progressState.progress.streakCount
                          : 0;
                      void flip() => bloc.add(const FlipFlashcardEvent());
                      void answer(bool memorized) => bloc.add(
                        AnswerFlashcardEvent(isMemorized: memorized),
                      );

                      return SingleChildScrollView(
                        key: ValueKey(
                          state is FlashcardInProgress
                              ? state.currentIndex
                              : -1,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (viewport.maxHeight - 32).clamp(
                              0.0,
                              double.infinity,
                            ),
                          ),
                          child: switch (state) {
                            FlashcardLoading() => Center(
                              child: CircularProgressIndicator(
                                value: MediaQuery.disableAnimationsOf(context)
                                    ? 0
                                    : null,
                              ),
                            ),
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
                                  onPressed: () => bloc.add(
                                    StartFlashcardSessionEvent(deckId),
                                  ),
                                  child: Text(l.tryAgain),
                                ),
                              ],
                            ),
                            FlashcardCompleted(
                              :final result,
                              :final cardIds,
                              :final hasMoreCards,
                            ) =>
                              FlashcardCompleteView(
                                result: result,
                                hasMoreCards: hasMoreCards,
                                onQuizBatch: () => context.push(
                                  AppRoutes.deckQuizPath(deckId),
                                  extra: cardIds,
                                ),
                                onNextBatch: hasMoreCards
                                    ? () => bloc.add(
                                        StartFlashcardSessionEvent(deckId),
                                      )
                                    : null,
                                onFinish: exitSession,
                              ),
                            FlashcardInProgress(
                              :final currentCard,
                              :final currentIndex,
                              :final totalCards,
                              :final isFlipped,
                            ) =>
                              Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _FlashcardHeader(
                                    deckName: deck?.name,
                                    difficulty: deck?.difficulty,
                                    streakCount: streakCount,
                                    activeDate:
                                        streakCount > 0 &&
                                            progressState
                                                is DeckProgressLoaded &&
                                            progressState.progress
                                                .dayStat(
                                                  progressState
                                                      .progress
                                                      .referenceDate,
                                                )
                                                .hasActivity
                                        ? progressState.progress.referenceDate
                                        : null,
                                    current: currentIndex + 1,
                                    total: totalCards,
                                    onBack: exitSession,
                                  ),
                                  _CardStack(
                                    flipped: isFlipped,
                                    enter: currentIndex > 0,
                                    child: FlashcardCardView(
                                      deckId: deckId,
                                      card: currentCard,
                                      isFlipped: isFlipped,
                                      onFlip: flip,
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      const SizedBox(height: 10),
                                      Text(
                                        isFlipped
                                            ? l.flashcard_assess
                                            : l.flashcard_instruction,
                                        textAlign: TextAlign.center,
                                        style: t.bodyMedium?.copyWith(
                                          color: c.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 76,
                                        ),
                                        child: Center(
                                          child: isFlipped
                                              ? FlashcardAssessmentRow(
                                                  onNotMemorized: () =>
                                                      answer(false),
                                                  onMemorized: () =>
                                                      answer(true),
                                                )
                                              : DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          30,
                                                        ),
                                                    gradient:
                                                        const LinearGradient(
                                                          colors: [
                                                            AppColors
                                                                .accuracyBlue,
                                                            AppColors
                                                                .accuracyTeal,
                                                          ],
                                                        ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: AppColors
                                                            .accuracyTeal
                                                            .withValues(
                                                              alpha: .22,
                                                            ),
                                                        blurRadius: 18,
                                                        offset: const Offset(
                                                          0,
                                                          5,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  child: EmbossedButton(
                                                    l.flashcard_flip_button,
                                                    leadingIcon:
                                                        Icons.cached_rounded,
                                                    color:
                                                        const EmbossedButtonColor(
                                                          foreground: AppColors
                                                              .darkOnPrimary,
                                                        ),
                                                    onPressed: flip,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                          },
                        ),
                      );
                    },
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FlashcardHeader extends StatelessWidget {
  const _FlashcardHeader({
    required this.deckName,
    required this.difficulty,
    required this.streakCount,
    required this.activeDate,
    required this.current,
    required this.total,
    required this.onBack,
  });

  final String? deckName;
  final String? difficulty;
  final int streakCount;
  final DateTime? activeDate;
  final int current;
  final int total;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l, :s, :isDark) = WidgetVars.of(context);
    final accent = isDark ? AppColors.accuracyMint : AppColors.accuracyTeal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleBackButton(onPressed: onBack),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.flashcard_title, style: t.titleLarge),
                  if (deckName != null)
                    Text(
                      [
                        deckName!,
                        if (difficulty != null && difficulty!.trim().isNotEmpty)
                          difficulty!,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.labelMedium,
                    ),
                ],
              ),
            ),
            if (streakCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: s.streakDark.withValues(alpha: .12),
                  border: Border.all(
                    color: s.streakDark.withValues(alpha: .35),
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StreakGlow(
                      activeDate: activeDate,
                      child: Icon(
                        Icons.local_fire_department_rounded,
                        size: 17,
                        color: s.streakDark,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l.home_streakDays(streakCount),
                      style: t.labelMedium?.copyWith(
                        color: s.streakDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(width: 6),
            Tooltip(
              message: l.flashcard_bookmark_label,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: c.surfaceContainerHighest,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.outlineVariant),
                ),
                child: Icon(
                  Icons.bookmark_rounded,
                  size: 19,
                  color: isDark
                      ? AppColors.accuracyBlue
                      : AppColors.accuracyTeal,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                l.flashcard_card_progress(current, total),
                style: t.labelLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            Icon(Icons.check_circle_rounded, size: 19, color: accent),
          ],
        ),
        const SizedBox(height: 8),
        StepProgressBar(
          current: current - 1,
          total: total,
          height: 5,
          spacing: 5,
          activeColor: accent,
          inactiveColor: c.surfaceContainerHighest,
          sweep: true,
        ),
      ],
    );
  }
}

class _CardStack extends StatefulWidget {
  const _CardStack({
    required this.child,
    required this.flipped,
    required this.enter,
  });
  final Widget child;
  final bool flipped, enter;
  @override
  State<_CardStack> createState() => _CardStackState();
}

class _CardStackState extends State<_CardStack>
    with SingleTickerProviderStateMixin {
  late final drag = AnimationController(
    vsync: this,
    lowerBound: -1,
    value: 0,
    upperBound: 1,
  );
  bool reduced = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced) drag.value = 0;
  }

  @override
  void didUpdateWidget(_CardStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.flipped != oldWidget.flipped) drag.value = 0;
  }

  @override
  void dispose() {
    drag.dispose();
    super.dispose();
  }

  void settle() => drag.animateTo(
    0,
    duration: const Duration(milliseconds: 180),
    curve: Curves.easeOutCubic,
  );
  Widget layer(Widget child, double rise, double zoom) => AnimatedBuilder(
    animation: drag,
    child: child,
    builder: (_, child) {
      final t = drag.value.abs();
      return Transform.translate(
        offset: Offset(0, -rise * t),
        child: Transform.scale(scale: 1 + zoom * t, child: child),
      );
    },
  );
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 14),
      child: LayoutBuilder(
        builder: (context, box) {
          final limit = box.maxWidth * .12;
          return GestureDetector(
            onHorizontalDragUpdate: reduced
                ? null
                : (event) {
                    if (limit > 0) {
                      drag.value = (drag.value + event.delta.dx / limit).clamp(
                        -1.0,
                        1.0,
                      );
                    }
                  },
            onHorizontalDragEnd: reduced ? null : (_) => settle(),
            onHorizontalDragCancel: reduced ? null : settle,
            child: Stack(
              children: [
                Positioned.fill(
                  top: 0,
                  child: layer(
                    Padding(
                      padding: const EdgeInsets.fromLTRB(26, 0, 26, 20),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest.withValues(
                            alpha: .35,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: colors.outlineVariant.withValues(alpha: .35),
                          ),
                        ),
                      ),
                    ),
                    5,
                    .018,
                  ),
                ),
                Positioned.fill(
                  top: 9,
                  child: layer(
                    Padding(
                      padding: const EdgeInsets.fromLTRB(13, 0, 13, 10),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest.withValues(
                            alpha: .6,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: colors.outlineVariant.withValues(alpha: .55),
                          ),
                        ),
                      ),
                    ),
                    9,
                    .035,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: AnimatedBuilder(
                    animation: drag,
                    builder: (_, child) => Transform.translate(
                      offset: Offset(limit * drag.value, 0),
                      child: child,
                    ),
                    child: widget.enter
                        ? MotionOnce(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            builder: (_, t, child) => Transform.translate(
                              offset: Offset(0, 9 * (1 - t)),
                              child: Transform.scale(
                                scale: .97 + .03 * t,
                                child: child,
                              ),
                            ),
                            child: widget.child,
                          )
                        : widget.child,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
