import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';

import '../bloc/deck_progress_state.dart';

class ProgressPeriodToggle extends StatelessWidget {
  final DeckProgressPeriodTab activeTab;
  final ValueChanged<DeckProgressPeriodTab> onTabSelected;

  const ProgressPeriodToggle({
    super.key,
    required this.activeTab,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :l, :isDark, :t) = WidgetVars.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: ShapeDecoration(
        color: c.surfaceContainer,
        shape: StadiumBorder(side: BorderSide(color: c.outlineVariant)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: activeTab == DeckProgressPeriodTab.month
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: .5,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color.alphaBlend(
                          AppColors.accuracyBlue.withValues(alpha: .35),
                          c.primaryContainer,
                        ),
                        Color.alphaBlend(
                          AppColors.accuracyIndigo.withValues(alpha: .24),
                          c.primaryContainer,
                        ),
                      ],
                    ),
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: (isDark ? c.primary : AppColors.accuracyTeal)
                            .withValues(alpha: .45),
                      ),
                    ),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: Row(
              children: [
                for (final tab in DeckProgressPeriodTab.values)
                  Expanded(
                    child: Semantics(
                      selected: activeTab == tab,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          foregroundColor: tab == activeTab
                              ? c.onSurface
                              : c.onSurfaceVariant,
                          textStyle: t.titleSmall,
                        ),
                        onPressed: () => onTabSelected(tab),
                        child: Text(
                          tab == DeckProgressPeriodTab.month
                              ? l.deck_progress_tab_month
                              : l.deck_progress_tab_year,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
