import 'package:bahasa/features/decks/domain/entities/deck_item.dart';

import 'deck_card_item.dart';

/// Specifies which metric is focused on the Deck Progress page.
enum DeckProgressMetricType {
  /// Focuses on consecutive study streak and active time per period.
  streak,

  /// Focuses on study accuracy percentage per period.
  accuracy,
}

/// The totals behind one calendar cell, its detail sheet and accuracy label.
class DeckPeriodStats {
  const DeckPeriodStats({
    required this.date,
    this.isMonth = false,
    this.activeTimeMs = 0,
    this.cardsPracticed = 0,
    this.correctAnswer = 0,
  });

  /// Local midnight on the first day of the period.
  final DateTime date;
  final bool isMonth;
  final int activeTimeMs;
  final int cardsPracticed;
  final int correctAnswer;

  bool get hasActivity => cardsPracticed > 0 || activeTimeMs > 0;
  int get activeMinutes =>
      activeTimeMs <= 0 ? 0 : (activeTimeMs / 60000).ceil();
  int get wrong => cardsPracticed - correctAnswer;
  double get accuracy =>
      cardsPracticed == 0 ? 0 : (correctAnswer / cardsPracticed).clamp(0, 1);
  int get accuracyPercent => cardsPracticed == 0
      ? 0
      : (correctAnswer * 100 / cardsPracticed).round().clamp(0, 100);

  static String dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

/// Represents one of the weakest cards in a deck or selected time period.
class WeakCardSummary {
  /// The underlying flashcard item.
  final DeckCardItem card;

  /// Number of incorrect answers recorded in the inspected period.
  final int wrongCount;

  /// Accuracy percentage (0..100) in the inspected period.
  final int accuracyPercent;

  /// Creates a [WeakCardSummary].
  const WeakCardSummary({
    required this.card,
    required this.wrongCount,
    required this.accuracyPercent,
  });
}

/// Complete progress dataset for the Active Time (Streak) and Accuracy pages.
class DeckProgressData {
  /// Deck metadata.
  final DeckItem deck;

  /// Current consecutive daily study streak for this deck.
  final int streakCount;

  /// Overall accuracy percentage (0..100) for this deck.
  final int overallAccuracyPercent;

  /// Map of `YYYY-MM-DD` date strings to their [DeckPeriodStats].
  final Map<String, DeckPeriodStats> dailyStatsByDateKey;

  /// Top 3 weakest cards overall in the deck.
  final List<WeakCardSummary> overallWeakestCards;

  /// Reference date used to build calendar and monthly views.
  final DateTime referenceDate;

  /// Creates a [DeckProgressData] entity.
  const DeckProgressData({
    required this.deck,
    required this.streakCount,
    required this.overallAccuracyPercent,
    required this.dailyStatsByDateKey,
    required this.overallWeakestCards,
    required this.referenceDate,
  });

  DeckPeriodStats dayStat(DateTime day) =>
      dailyStatsByDateKey[DeckPeriodStats.dateKey(day)] ??
      DeckPeriodStats(date: day);

  DateTime weekdayDate(int weekday) => DateTime(
    referenceDate.year,
    referenceDate.month,
    referenceDate.day - referenceDate.weekday + weekday,
  );

  /// Read at most 31 days, even when the deck has years of history.
  DeckPeriodStats monthStat(DateTime month) {
    var time = 0;
    var total = 0;
    var correct = 0;
    final days = DateTime(month.year, month.month + 1, 0).day;
    for (var day = 1; day <= days; day++) {
      final stat =
          dailyStatsByDateKey[DeckPeriodStats.dateKey(
            DateTime(month.year, month.month, day),
          )];
      if (stat == null) continue;
      time += stat.activeTimeMs;
      total += stat.cardsPracticed;
      correct += stat.correctAnswer;
    }
    return DeckPeriodStats(
      date: DateTime(month.year, month.month),
      isMonth: true,
      activeTimeMs: time,
      cardsPracticed: total,
      correctAnswer: correct,
    );
  }

  int? get thisMonthAccuracyPercent {
    final month = monthStat(referenceDate);
    return month.cardsPracticed == 0 ? null : month.accuracyPercent;
  }

  int get thisMonthActiveMinutes => monthStat(referenceDate).activeMinutes;
  int get lastMonthActiveMinutes =>
      monthStat(DateTime(referenceDate.year, referenceDate.month - 1))
          .activeMinutes;
}
