import 'package:bahasa/core/theme/app_colors.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';

import '../../domain/entities/deck_progress_data.dart';

class PeriodDetailBottomSheet extends StatelessWidget {
  const PeriodDetailBottomSheet({
    super.key,
    required this.detail,
    this.cards,
    this.onOpenCalendar,
  });

  final DeckPeriodStats detail;
  final Future<List<WeakCardSummary>>? cards;
  final VoidCallback? onOpenCalendar;

  static Future<void> show(
    BuildContext context,
    DeckPeriodStats detail, {
    bool animateDay = false,
    Future<List<WeakCardSummary>> Function()? loadCards,
    VoidCallback? onOpenCalendar,
  }) {
    late final cards = loadCards == null ? null : Future.sync(loadCards);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : animateDay
          ? const AnimationStyle(
              duration: Duration(milliseconds: 200),
              reverseDuration: Duration(milliseconds: 160),
            )
          : null,
      builder: (sheetContext) {
        final content = PeriodDetailBottomSheet(
          detail: detail,
          cards: cards,
          onOpenCalendar: onOpenCalendar,
        );
        final route = ModalRoute.of(sheetContext)?.animation;
        if (!animateDay ||
            route == null ||
            MediaQuery.disableAnimationsOf(sheetContext)) {
          return content;
        }
        return FadeTransition(
          opacity: route.drive(CurveTween(curve: Curves.easeOutCubic)),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: content,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l, :isDark) = WidgetVars.of(context);
    final dates = MaterialLocalizations.of(context);
    final title = detail.isMonth
        ? dates.formatMonthYear(detail.date)
        : dates.formatFullDate(detail.date);
    final hasScore = detail.cardsPracticed > 0;
    final accent = isDark ? AppColors.accuracyBlue : AppColors.accuracyTeal;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.calendar_month_rounded, color: accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title, style: t.titleMedium),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: l.deck_history_sheet_close,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!detail.hasActivity)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  detail.isMonth
                      ? l.deck_progress_empty_month
                      : l.deck_progress_empty_day,
                  textAlign: TextAlign.center,
                  style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                ),
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: accent.withValues(alpha: .22)),
                ),
                child: Column(
                  children: [
                    _Stat(
                      label: l.deck_progress_metric_accurate,
                      value: hasScore ? '${detail.accuracyPercent}%' : '—',
                      prominent: true,
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: detail.accuracy,
                      minHeight: 7,
                      color: accent,
                      backgroundColor: c.onSurface.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(8),
                      semanticsLabel: l.deck_progress_metric_accurate,
                    ),
                    const SizedBox(height: 12),
                    _Stat(
                      label: l.deck_progress_metric_card,
                      value: '${detail.cardsPracticed}',
                    ),
                    _Stat(
                      label: l.deck_progress_correct,
                      value: '${detail.correctAnswer}',
                    ),
                    _Stat(
                      label: l.deck_progress_incorrect,
                      value: '${detail.wrong}',
                    ),
                    _Stat(
                      label: l.deck_progress_metric_active,
                      value: l.deck_history_minutes_badge(detail.activeMinutes),
                    ),
                  ],
                ),
              ),
              if (cards != null)
                FutureBuilder<List<WeakCardSummary>>(
                  future: cards,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(l.deck_progress_cards_error),
                      );
                    }
                    final results = snapshot.data;
                    if (results == null) {
                      return const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (results.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        Text(
                          l.deck_progress_weakest_cards_title,
                          style: t.titleSmall,
                        ),
                        for (final item in results) _WeakCardRow(item: item),
                      ],
                    );
                  },
                ),
            ],
            if (onOpenCalendar != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.calendar_view_month_rounded),
                label: Text(l.deck_progress_open_calendar),
                style: FilledButton.styleFrom(
                  foregroundColor: AppColors.mainText,
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  onOpenCalendar!();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    this.prominent = false,
  });

  final String label;
  final String value;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c) = WidgetVars.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: prominent
                  ? t.titleMedium
                  : t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: prominent
                  ? t.headlineSmall?.copyWith(fontWeight: FontWeight.w900)
                  : t.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeakCardRow extends StatelessWidget {
  const _WeakCardRow({required this.item});

  final WeakCardSummary item;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.card.translation, style: t.titleSmall),
          Text(
            item.card.defaultLanguage,
            style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(
            '${l.deck_progress_wrong_count(item.wrongCount)}  ·  ${l.deck_progress_accurate_percent(item.accuracyPercent)}',
            style: t.labelMedium,
          ),
        ],
      ),
    );
  }
}
