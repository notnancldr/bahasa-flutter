import 'package:bahasa/features/decks/presentation/widgets/period_segment.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';

import '../../domain/entities/deck_history_period.dart';

/// Segmented pill toggle switching between "Minggu ini", "Bulan ini", and "Tahun ini".
class DeckHistoryPeriodToggle extends StatelessWidget {
  /// Currently selected period filter.
  final DeckHistoryPeriod activePeriod;

  /// Callback dispatched when user taps another period tab.
  final ValueChanged<DeckHistoryPeriod> onPeriodChanged;

  /// Creates a [DeckHistoryPeriodToggle].
  const DeckHistoryPeriodToggle({
    super.key,
    required this.activePeriod,
    required this.onPeriodChanged,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :l) = WidgetVars.of(context);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.outlineVariant, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: PeriodSegment(
              label: l.deck_history_period_week,
              isSelected: activePeriod == DeckHistoryPeriod.week,
              onPressed: () => onPeriodChanged(DeckHistoryPeriod.week),
            ),
          ),
          Expanded(
            child: PeriodSegment(
              label: l.deck_history_period_month,
              isSelected: activePeriod == DeckHistoryPeriod.month,
              onPressed: () => onPeriodChanged(DeckHistoryPeriod.month),
            ),
          ),
          Expanded(
            child: PeriodSegment(
              label: l.deck_history_period_year,
              isSelected: activePeriod == DeckHistoryPeriod.year,
              onPressed: () => onPeriodChanged(DeckHistoryPeriod.year),
            ),
          ),
        ],
      ),
    );
  }
}
