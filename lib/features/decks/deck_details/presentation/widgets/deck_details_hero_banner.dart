import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/features/decks/domain/entities/deck_item.dart';
import 'package:country_flags/country_flags.dart';
import 'package:flutter/material.dart';

/// Solid deck identity panel.
class DeckDetailsHeroBanner extends StatelessWidget {
  const DeckDetailsHeroBanner({
    super.key,
    required this.deck,
    required this.cardCount,
  });
  final DeckItem deck;
  final int cardCount;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);
    final difficulty = switch (deck.difficulty.toLowerCase()) {
      'beginner' => l.deck_gen_diff_beginner,
      'expert' => l.deck_gen_diff_expert,
      _ => l.deck_gen_diff_intermediate,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outlineVariant),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: CountryFlag.fromLanguageCode(
              deck.language,
              theme: const ImageTheme(
                width: 68,
                height: 45,
                shape: RoundedRectangle(10),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(deck.name, textAlign: TextAlign.center, style: t.titleLarge),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              _Badge(text: difficulty),
              _Badge(text: l.home_cardsCount(cardCount)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: Theme.of(context).textTheme.labelLarge),
    );
  }
}
