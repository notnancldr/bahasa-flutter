import 'package:bahasa/features/decks/generate_deck/presentation/bloc/generate_deck_state.dart';
import 'package:bahasa/features/decks/generate_deck/presentation/widgets/chunk_progress_card.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Progress view displayed during AI deck generation.
class DeckGenerationProgressView extends StatelessWidget {
  final VoidCallback onRunInBackground;
  final int collectedCards;
  final int totalCards;
  final GenerateDeckInProgressState? progressState;

  const DeckGenerationProgressView({
    super.key,
    this.progressState,
    required this.onRunInBackground,
    this.collectedCards = 0,
    required this.totalCards,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :s, :l) = WidgetVars.of(context);

    final progress = GenerationCount(
      count: collectedCards,
      instant: progressState == null,
      builder: (shown) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Progress ring with center book icon
          SizedBox(
            width: 140,
            height: 140,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 140,
                  height: 140,
                  child: CircularProgressIndicator(
                    value: totalCards == 0
                        ? 0
                        : (shown / totalCards).clamp(0.0, 1.0),
                    strokeWidth: 8,
                    backgroundColor: c.outlineVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(s.primaryDark),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: c.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Symbols.menu_book,
                    size: 26,
                    color: s.primaryDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Title & Subtitle
          Text(
            l.deck_gen_progress_title,
            style: t.titleMedium?.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: c.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          ChunkProgressCard(
            state: progressState,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                l.deck_gen_cards_collected_progress(shown, totalCards),
                style: t.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: c.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );

    return Column(
      children: [
        Expanded(
          child: Center(child: SingleChildScrollView(child: progress)),
        ),
        const SizedBox(height: 12),
        EmbossedButton(
          l.deck_run_in_background,
          onPressed: onRunInBackground,
          type: EmbossedButtonType.outlined,
        ),
      ],
    );
  }
}
