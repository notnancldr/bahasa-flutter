import 'package:bahasa/features/decks/presentation/widgets/period_segment.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';

import '../bloc/deck_progress_state.dart';

/// Segmented pill toggle switching between `Bulan` (Monthly Bar Chart)
/// and `Tahun` (Calendar Heatmap) on the Deck Progress page.
class ProgressPeriodToggle extends StatelessWidget {
  /// Currently active period tab.
  final DeckProgressPeriodTab activeTab;

  /// Callback invoked when the user selects a tab.
  final ValueChanged<DeckProgressPeriodTab> onTabSelected;

  /// Creates a [ProgressPeriodToggle].
  const ProgressPeriodToggle({
    super.key,
    required this.activeTab,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :l) = WidgetVars.of(context);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.outline, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: PeriodSegment(
              label: l.deck_progress_tab_month,
              isSelected: activeTab == DeckProgressPeriodTab.month,
              onPressed: () => onTabSelected(DeckProgressPeriodTab.month),
            ),
          ),
          Expanded(
            child: PeriodSegment(
              label: l.deck_progress_tab_year,
              isSelected: activeTab == DeckProgressPeriodTab.year,
              onPressed: () => onTabSelected(DeckProgressPeriodTab.year),
            ),
          ),
        ],
      ),
    );
  }
}
