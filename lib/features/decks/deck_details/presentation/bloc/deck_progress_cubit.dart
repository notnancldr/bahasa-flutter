import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/deck_progress_data.dart';
import '../../domain/usecases/get_deck_progress_usecase.dart';
import 'deck_progress_state.dart';

class DeckProgressCubit extends Cubit<DeckProgressState> {
  final GetDeckProgressUseCase getDeckProgressUseCase;
  final String _deckId;

  DeckProgressCubit(this._deckId, {required this.getDeckProgressUseCase})
    : super(const DeckProgressLoading());

  Future<void> loadProgress({
    DateTime? referenceDate,
    DeckProgressPeriodTab initialTab = DeckProgressPeriodTab.month,
  }) async {
    emit(const DeckProgressLoading());
    try {
      final data = await getDeckProgressUseCase(
        _deckId,
        referenceDate: referenceDate,
      );
      if (isClosed) return;
      final today = data.referenceDate;
      emit(
        DeckProgressLoaded(
          progress: data,
          activeTab: initialTab,
          focusedMonth: DateTime(today.year, today.month),
        ),
      );
    } catch (_) {
      if (!isClosed) emit(const DeckProgressError());
    }
  }

  void showPeriod(DeckProgressPeriodTab tab, {DateTime? month}) {
    final current = state;
    if (current is! DeckProgressLoaded) return;
    final date = month ?? current.focusedMonth;
    final today = current.progress.referenceDate;
    final limit = DateTime(today.year, today.month);
    final focus = DateTime(date.year, date.month);
    emit(
      DeckProgressLoaded(
        progress: current.progress,
        activeTab: tab,
        focusedMonth: focus.isAfter(limit) ? limit : focus,
      ),
    );
  }

  void movePeriod(int direction) {
    final current = state;
    if (current is! DeckProgressLoaded) return;
    final date = current.focusedMonth;
    final months = current.isMonth ? direction : direction * 12;
    showPeriod(
      current.activeTab,
      month: DateTime(date.year, date.month + months),
    );
  }

  /// Load only the optional card list after showing the cached totals.
  Future<List<WeakCardSummary>> weakestCards(DeckPeriodStats period) {
    final date = period.date;
    final next = period.isMonth
        ? DateTime(date.year, date.month + 1)
        : DateTime(date.year, date.month, date.day + 1);
    return getDeckProgressUseCase.getWeakestCardsForRange(
      _deckId,
      startEpochMs: date.millisecondsSinceEpoch,
      endEpochMs: next.millisecondsSinceEpoch - 1,
    );
  }
}
