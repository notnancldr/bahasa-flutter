import '../../domain/entities/deck_progress_data.dart';

enum DeckProgressPeriodTab { month, year }

sealed class DeckProgressState {
  const DeckProgressState();
}

final class DeckProgressLoading extends DeckProgressState {
  const DeckProgressLoading();
}

final class DeckProgressLoaded extends DeckProgressState {
  final DeckProgressData progress;
  final DeckProgressPeriodTab activeTab;
  final DateTime focusedMonth;

  const DeckProgressLoaded({
    required this.progress,
    required this.activeTab,
    required this.focusedMonth,
  });

  bool get isMonth => activeTab == DeckProgressPeriodTab.month;

  bool get canAdvance {
    final now = progress.referenceDate;
    return isMonth
        ? focusedMonth.isBefore(DateTime(now.year, now.month))
        : focusedMonth.year < now.year;
  }
}

final class DeckProgressError extends DeckProgressState {
  const DeckProgressError();
}
