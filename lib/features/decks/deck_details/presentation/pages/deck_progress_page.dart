import 'package:bahasa/core/router/app_routes.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/circle_back_button.dart';
import 'package:bahasa/features/decks/decks_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../domain/entities/deck_progress_data.dart';
import '../bloc/deck_progress_cubit.dart';
import '../bloc/deck_progress_state.dart';
import '../widgets/period_detail_bottom_sheet.dart';
import '../widgets/progress_calendar_heatmap.dart';
import '../widgets/progress_hero_header.dart';
import '../widgets/progress_monthly_bar_chart.dart';
import '../widgets/progress_period_toggle.dart';
import '../widgets/weekly_streaks_card.dart';

class DeckProgressPage extends StatelessWidget {
  final String deckId;
  final DeckProgressMetricType metricType;
  final DeckProgressCubit? cubit;

  const DeckProgressPage({
    super.key,
    required this.deckId,
    required this.metricType,
    this.cubit,
  });

  DeckProgressPeriodTab get _initialTab => DeckProgressPeriodTab.month;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:l) = WidgetVars.of(context);
    return BlocProvider<DeckProgressCubit>(
      create: (_) =>
          (cubit ?? DecksDependencies.createDeckProgressCubit(deckId))
            ..loadProgress(initialTab: _initialTab),
      child: Scaffold(
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: BlocBuilder<DeckProgressCubit, DeckProgressState>(
                builder: (context, state) {
                  final controller = context.read<DeckProgressCubit>();
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _topBar(context),
                        const SizedBox(height: 12),
                        switch (state) {
                          DeckProgressLoading() => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          DeckProgressError() => Column(
                            children: [
                              Text(l.deck_progress_load_error),
                              OutlinedButton(
                                onPressed: () => controller.loadProgress(
                                  initialTab: _initialTab,
                                ),
                                child: Text(l.tryAgain),
                              ),
                            ],
                          ),
                          DeckProgressLoaded() => _content(context, state),
                        },
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    final WidgetVars(:t, :c, :l) = WidgetVars.of(context);
    final accent = c.primary;
    return Row(
      children: [
        const CircleBackButton(),
        Expanded(
          child: Text(
            metricType == DeckProgressMetricType.streak
                ? l.deck_progress_streak_title
                : l.deck_progress_accuracy_title,
            textAlign: TextAlign.center,
            style: t.titleMedium,
          ),
        ),
        IconButton(
          onPressed: () => context.push(AppRoutes.deckHistoryPath(deckId)),
          tooltip: l.deck_details_history_tooltip,
          style: IconButton.styleFrom(
            foregroundColor: accent,
            backgroundColor: accent.withValues(alpha: .12),
            minimumSize: Size.zero,
            padding: const EdgeInsets.all(7),
            side: BorderSide(color: accent.withValues(alpha: .3)),
          ),
          icon: const Icon(Symbols.history, size: 19),
        ),
      ],
    );
  }

  Widget _content(BuildContext context, DeckProgressLoaded state) {
    final controller = context.read<DeckProgressCubit>();
    final progress = state.progress;
    void openDetail(DeckPeriodStats detail) {
      PeriodDetailBottomSheet.show(
        context,
        detail,
        animateDay:
            metricType == DeckProgressMetricType.accuracy && !detail.isMonth,
        loadCards: detail.wrong > 0
            ? () => controller.weakestCards(detail)
            : null,
        onOpenCalendar:
            detail.isMonth && !detail.date.isAfter(progress.referenceDate)
            ? () => controller.showPeriod(
                DeckProgressPeriodTab.month,
                month: detail.date,
              )
            : null,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProgressHeroHeader(metricType: metricType, progress: progress),
        const SizedBox(height: 18),
        WeeklyStreaksCard(progress: progress, onDayTap: openDetail),
        const SizedBox(height: 16),
        ProgressPeriodToggle(
          activeTab: state.activeTab,
          onTabSelected: controller.showPeriod,
        ),
        _periodNavigation(context, state),
        if (state.isMonth)
          ProgressCalendarHeatmap(
            month: state.focusedMonth,
            progress: progress,
            metricType: metricType,
            onDayTap: openDetail,
          )
        else
          ProgressMonthlyBarChart(
            year: state.focusedMonth.year,
            progress: progress,
            metricType: metricType,
            onMonthTap: openDetail,
          ),
        const SizedBox(height: 16),
        _PeriodSummary(
          progress: progress,
          month: state.focusedMonth,
          isMonth: state.isMonth,
        ),
      ],
    );
  }

  Widget _periodNavigation(BuildContext context, DeckProgressLoaded state) {
    final WidgetVars(:l, :t) = WidgetVars.of(context);
    final dates = MaterialLocalizations.of(context);
    final controller = context.read<DeckProgressCubit>();
    return Row(
      children: [
        IconButton(
          onPressed: () => controller.movePeriod(-1),
          tooltip: state.isMonth
              ? dates.previousMonthTooltip
              : l.deck_progress_previous_year,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              state.isMonth
                  ? dates.formatMonthYear(state.focusedMonth)
                  : dates.formatYear(state.focusedMonth),
              textAlign: TextAlign.center,
              style: t.titleSmall,
            ),
          ),
        ),
        IconButton(
          onPressed: state.canAdvance ? () => controller.movePeriod(1) : null,
          tooltip: state.isMonth
              ? dates.nextMonthTooltip
              : l.deck_progress_next_year,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class _PeriodSummary extends StatelessWidget {
  const _PeriodSummary({
    required this.progress,
    required this.month,
    required this.isMonth,
  });
  final DeckProgressData progress;
  final DateTime month;
  final bool isMonth;

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :l) = WidgetVars.of(context);
    final stats = isMonth
        ? [progress.monthStat(month)]
        : [
            for (var i = 1; i <= 12; i++)
              progress.monthStat(DateTime(month.year, i)),
          ];
    final minutes = (stats.fold<int>(0, (n, s) => n + s.activeTimeMs) / 60000)
        .ceil();
    final correct = stats.fold<int>(0, (n, s) => n + s.correctAnswer);
    final total = stats.fold<int>(0, (n, s) => n + s.cardsPracticed);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.outlineVariant),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          Widget item(IconData icon, String label) => ConstrainedBox(
            constraints: BoxConstraints(maxWidth: box.maxWidth),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: c.primary),
                const SizedBox(width: 8),
                Flexible(child: Text(label, style: t.titleSmall)),
              ],
            ),
          );
          return Wrap(
            spacing: 24,
            runSpacing: 12,
            children: [
              item(Icons.schedule, l.deck_history_minutes_badge(minutes)),
              item(
                Icons.check_circle_outline,
                l.deck_history_score_badge(correct, total),
              ),
            ],
          );
        },
      ),
    );
  }
}
