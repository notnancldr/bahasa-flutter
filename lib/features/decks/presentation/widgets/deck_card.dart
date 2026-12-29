import 'package:bahasa/core/utils/widget_var.dart';
import 'package:country_flags/country_flags.dart';
import 'package:flutter/material.dart';

import '../../domain/entities/deck_item.dart';

/// A solid deck tile with the same selection behavior as the deck list.
class DeckCard extends StatelessWidget {
  final DeckItem deck;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const DeckCard({
    super.key,
    required this.deck,
    required this.isSelectionMode,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :l) = WidgetVars.of(context);
    final radius = BorderRadius.circular(16);
    final difficulty = switch (deck.difficulty.toLowerCase()) {
      'beginner' => l.deck_gen_diff_beginner,
      'intermediate' => l.deck_gen_diff_intermediate,
      'expert' => l.deck_gen_diff_expert,
      _ => deck.difficulty,
    };
    return Material(
      color: c.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: isSelected ? c.primary : c.outlineVariant,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CountryFlag.fromLanguageCode(
                    deck.language,
                    theme: const ImageTheme(
                      width: 48,
                      height: 32,
                      shape: RoundedRectangle(6),
                    ),
                  ),
                  const Spacer(),
                  if (isSelectionMode)
                    Icon(
                      isSelected ? Icons.check_circle : Icons.circle_outlined,
                      color: isSelected ? c.primary : c.onSurfaceVariant,
                    ),
                ],
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  deck.name,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                difficulty,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
