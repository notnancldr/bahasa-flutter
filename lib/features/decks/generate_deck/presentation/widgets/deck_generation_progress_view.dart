import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Progress view displayed during AI deck generation.
class DeckGenerationProgressView extends StatelessWidget {
  final VoidCallback onRunInBackground;
  final int collectedCards;
  final int totalCards;

  const DeckGenerationProgressView({
    super.key,
    required this.onRunInBackground,
    this.collectedCards = 0,
    required this.totalCards,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :s, :l) = WidgetVars.of(context);

    final progress = Column(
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
                  value: collectedCards == 0
                      ? null
                      : collectedCards / totalCards,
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
                child: Icon(Symbols.menu_book, size: 26, color: s.primaryDark),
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            l.deck_gen_cards_collected_progress(collectedCards, totalCards),
            style: t.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: c.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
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
