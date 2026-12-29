import 'dart:math' as math;

import 'package:bahasa/features/voice/speaker.dart';
import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/features/decks/deck_details/domain/entities/deck_card_item.dart';
import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';

class FlashcardCardView extends StatefulWidget {
  /// The vocabulary card to display.
  final DeckCardItem card;
  final String deckId;

  /// Whether the card is currently flipped to the Answer side.
  final bool isFlipped;

  /// Callback invoked when the card surface is flipped.
  final VoidCallback onFlip;

  /// Creates a [FlashcardCardView].
  const FlashcardCardView({
    super.key,
    this.deckId = '',
    required this.card,
    required this.isFlipped,
    required this.onFlip,
  });

  @override
  State<FlashcardCardView> createState() => _FlashcardCardViewState();
}

class _FlashcardCardViewState extends State<FlashcardCardView>
    with SingleTickerProviderStateMixin {
  late final turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: target,
  );
  double get target => widget.isFlipped ? 1 : 0;
  bool reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced) turn.value = target;
  }

  @override
  void didUpdateWidget(FlashcardCardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.card.idCard != widget.card.idCard || reduced) {
      turn.value = target;
    } else if (oldWidget.isFlipped != widget.isFlipped) {
      HapticFeedback.selectionClick();
      turn.animateTo(target, curve: Curves.easeInOutCubic);
    }
  }

  @override
  void dispose() {
    turn.dispose();
    super.dispose();
  }

  Widget face(bool back, Widget child) => AnimatedBuilder(
    animation: turn,
    child: child,
    builder: (context, child) {
      final hidden = (turn.value >= .5) != back;
      return IgnorePointer(
        ignoring: hidden,
        child: ExcludeFocus(
          excluding: hidden,
          child: ExcludeSemantics(
            excluding: hidden,
            child: TickerMode(
              enabled: !hidden,
              child: Opacity(opacity: hidden ? 0 : 1, child: child),
            ),
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    liveRegion: true,
    child: GestureDetector(
      onTap: widget.onFlip,
      child: AnimatedBuilder(
        animation: turn,
        child: Stack(
          alignment: Alignment.center,
          children: [
            face(
              false,
              _QuestionCardFace(deckId: widget.deckId, card: widget.card),
            ),
            face(true, _AnswerCardFace(card: widget.card)),
          ],
        ),
        builder: (context, child) {
          final t = turn.value;
          return GestureDetector(
            onHorizontalDragStart: turn.isAnimating ? (_) {} : null,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .001)
                ..rotateY(math.pi * (t < .5 ? t : t - 1)),
              child: child,
            ),
          );
        },
      ),
    ),
  );
}

class _QuestionCardFace extends StatelessWidget {
  final DeckCardItem card;

  final String deckId;
  const _QuestionCardFace({required this.deckId, required this.card});

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: (MediaQuery.sizeOf(context).height * .39).clamp(
          205.0,
          330.0,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              AppColors.accuracyTeal.withValues(alpha: .12),
              Theme.of(context).colorScheme.surfaceContainer,
            ),
            Theme.of(context).colorScheme.surfaceContainerHighest,
            Color.alphaBlend(
              AppColors.accuracyBlue.withValues(alpha: .09),
              Theme.of(context).colorScheme.surfaceContainer,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color:
              (WidgetVars.of(context).isDark
                      ? AppColors.accuracyMint
                      : AppColors.accuracyTeal)
                  .withValues(alpha: .65),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.accuracyTeal.withValues(
              alpha: WidgetVars.of(context).isDark ? .13 : .08,
            ),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 190),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accuracyBlue.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.accuracyBlue.withValues(alpha: .35),
                    ),
                  ),
                  child: Text(
                    l.flashcard_question_label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: c.onSurface,
                      letterSpacing: .4,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onHorizontalDragStart: (_) {},
                child: Speaker(
                  key: ValueKey(card.idCard),
                  deck: deckId,
                  id: card.idCard,
                  text: card.translation,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  card.translation,
                  textAlign: TextAlign.center,
                  style: t.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontSize: 28,
                    color: c.onSurface,
                  ),
                ),
                if (card.phoneticLang.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    card.phoneticLang,
                    textAlign: TextAlign.center,
                    style: t.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: c.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(Symbols.cached, size: 16, color: c.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                l.flashcard_tap_to_flip,
                style: t.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: c.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnswerCardFace extends StatelessWidget {
  final DeckCardItem card;

  const _AnswerCardFace({required this.card});

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);
    final subtitleParts = <String>[
      if (card.translation.trim().isNotEmpty) card.translation.trim(),
      if (card.phoneticLang.trim().isNotEmpty) card.phoneticLang.trim(),
    ];

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: (MediaQuery.sizeOf(context).height * .39).clamp(
          205.0,
          330.0,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary, width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            l.flashcard_answer_label,
            style: t.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: c.onSurfaceVariant,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  card.defaultLanguage,
                  textAlign: TextAlign.center,
                  style: t.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontSize: 25,
                    color: c.onSurface,
                  ),
                ),
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitleParts.join(' \u2022 '),
                    textAlign: TextAlign.center,
                    style: t.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: c.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (card.additionalContext.trim().isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.outline, width: 1),
              ),
              child: Text(
                card.additionalContext,
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(
                  fontSize: 11.5,
                  height: 1.4,
                  color: c.onSurfaceVariant,
                ),
              ),
            )
          else
            const SizedBox.shrink(),
        ],
      ),
    );
  }
}
