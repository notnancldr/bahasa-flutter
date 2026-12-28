import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';

import '../../domain/entities/deck_details_data.dart';

class DeckLearningStatusCard extends StatelessWidget {
  const DeckLearningStatusCard({super.key, required this.data});

  final DeckDetailsData data;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l, :s, :isDark) = WidgetVars.of(context);
    final colors = [
      c.outlineVariant,
      isDark ? AppColors.accuracyBlue : AppColors.accuracyTeal,
      s.success,
    ];
    final values = [data.newCount, data.learningCount, data.masteredCount];
    final labels = [
      l.deck_learning_new,
      l.deck_learning_learning,
      l.deck_learning_mastered,
    ];
    final total = data.cards.length;
    final learned = data.learnedCount;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.deck_learning_progress(learned, total),
                  style: t.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 9,
              child: total == 0
                  ? ColoredBox(color: c.surfaceContainerHighest)
                  : Row(
                      children: [
                        for (var i = 0; i < values.length; i++)
                          if (values[i] > 0)
                            Expanded(
                              flex: values[i],
                              child: ColoredBox(color: colors[i]),
                            ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (var i = 0; i < values.length; i++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: colors[i],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text('${labels[i]} · ${values[i]}', style: t.labelMedium),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
