import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Row of two large self-assessment buttons ("Belum hafal" and "Sudah hafal")
/// displayed after the user flips a flashcard.
class FlashcardAssessmentRow extends StatelessWidget {
  /// Callback invoked when the user taps "Belum hafal" (`false`).
  final VoidCallback onNotMemorized;

  /// Callback invoked when the user taps "Sudah hafal" (`true`).
  final VoidCallback onMemorized;

  /// Creates a [FlashcardAssessmentRow].
  const FlashcardAssessmentRow({
    super.key,
    required this.onNotMemorized,
    required this.onMemorized,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:l, :c) = WidgetVars.of(context);

    Widget action(
      String label,
      IconData icon,
      Color background,
      Color foreground,
      VoidCallback onPressed,
    ) {
      return Expanded(
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            foregroundColor: foreground,
            backgroundColor: background,
            minimumSize: const Size(48, 76),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            visualDensity: VisualDensity.standard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24, weight: 700),
              const SizedBox(height: 4),
              Text(label, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        action(
          l.flashcard_not_memorized,
          Symbols.replay,
          c.secondaryContainer,
          c.onSecondaryContainer,
          onNotMemorized,
        ),
        const SizedBox(width: 12),
        action(
          l.flashcard_memorized,
          Symbols.check,
          c.primaryContainer,
          c.onPrimaryContainer,
          onMemorized,
        ),
      ],
    );
  }
}
