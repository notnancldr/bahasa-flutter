import 'dart:io';

import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/main_db_loader.dart';
import 'package:bahasa/features/decks/domain/entities/deck_item.dart';
import 'package:sqlite3/common.dart';

import '../../domain/entities/deck_card_item.dart';
import '../../domain/entities/deck_details_data.dart';
import '../../domain/entities/deck_progress_data.dart';

/// Local SQLite data source contract for Deck Details and Deck Progress.
abstract class DeckDetailsLocalDataSource {
  /// Loads the deck metadata, cards, streak, and overall accuracy for [deckId].
  Future<DeckDetailsData> getDeckDetails(String deckId);

  /// Loads the detailed progress metrics (weekly, monthly, calendar, weakest cards) for [deckId].
  Future<DeckProgressData> getDeckProgress(
    String deckId, {
    DateTime? referenceDate,
  });

  /// Queries the top 3 weakest cards for [deckId] within `[startEpochMs, endEpochMs]`.
  Future<List<WeakCardSummary>> getWeakestCardsForRange(
    String deckId, {
    required int startEpochMs,
    required int endEpochMs,
  });
}

/// SQLite implementation of [DeckDetailsLocalDataSource].
class DeckDetailsLocalDataSourceImpl implements DeckDetailsLocalDataSource {
  final MainDbLoader _mainDbLoader;
  final DeckDbLoader _deckDbLoader;
  final Directory? _overrideStorageDirectory;

  /// Creates a [DeckDetailsLocalDataSourceImpl].
  const DeckDetailsLocalDataSourceImpl({
    this._mainDbLoader = const MainDbLoader(),
    this._deckDbLoader = const DeckDbLoader(),
    this._overrideStorageDirectory,
  });

  @override
  Future<DeckDetailsData> getDeckDetails(String deckId) async {
    final deck = await _loadDeckItem(deckId);
    final deckDb = await _deckDbLoader.openDeckDatabase(
      deckId,
      overrideDirectory: _overrideStorageDirectory,
    );

    try {
      final cards = _queryCards(deckDb);
      final statsRows = deckDb.select('''
        SELECT date, totalActiveTime, cardsPracticed, correctAnswer
        FROM daily_deck_stats
        ORDER BY date DESC;
      ''');

      final streakCount = _calculateStreak(statsRows, DateTime.now());
      final accuracyPercent = _calculateOverallAccuracy(statsRows, cards);

      return DeckDetailsData(
        deck: deck,
        cards: cards,
        streakCount: streakCount,
        accuracyPercent: accuracyPercent,
      );
    } finally {
      deckDb.close();
    }
  }

  @override
  Future<DeckProgressData> getDeckProgress(
    String deckId, {
    DateTime? referenceDate,
  }) async {
    final now = referenceDate ?? DateTime.now();
    final deck = await _loadDeckItem(deckId);
    final deckDb = await _deckDbLoader.openDeckDatabase(
      deckId,
      overrideDirectory: _overrideStorageDirectory,
    );

    try {
      final cards = _queryCards(deckDb);
      final statsRows = deckDb.select('''
        SELECT date, totalActiveTime, cardsPracticed, correctAnswer
        FROM daily_deck_stats
        ORDER BY date DESC;
      ''');

      final streakCount = _calculateStreak(statsRows, now);
      final overallAccuracyPercent = _calculateOverallAccuracy(
        statsRows,
        cards,
      );

      final dailyStatsByDateKey = <String, DeckPeriodStats>{};
      for (final row in statsRows) {
        final dateStr = row['date'] as String?;
        if (dateStr == null) continue;
        final parsed = DateTime.tryParse(dateStr);
        if (parsed == null) continue;
        final normalized = DateTime(parsed.year, parsed.month, parsed.day);
        final key = formatDateKey(normalized);
        dailyStatsByDateKey[key] = DeckPeriodStats(
          date: normalized,
          activeTimeMs: row['totalActiveTime'] as int? ?? 0,
          cardsPracticed: row['cardsPracticed'] as int? ?? 0,
          correctAnswer: row['correctAnswer'] as int? ?? 0,
        );
      }

      final overallWeakestCards = _queryWeakestCardsOverall(deckDb, cards);

      return DeckProgressData(
        deck: deck,
        streakCount: streakCount,
        overallAccuracyPercent: overallAccuracyPercent,
        dailyStatsByDateKey: dailyStatsByDateKey,
        overallWeakestCards: overallWeakestCards,
        referenceDate: now,
      );
    } finally {
      deckDb.close();
    }
  }

  @override
  Future<List<WeakCardSummary>> getWeakestCardsForRange(
    String deckId, {
    required int startEpochMs,
    required int endEpochMs,
  }) async {
    final deckDb = await _deckDbLoader.openDeckDatabase(
      deckId,
      overrideDirectory: _overrideStorageDirectory,
    );

    try {
      // Daily stats count a session on its completion date, even across midnight.
      final rows = deckDb.select(
        '''
        SELECT c.*, COUNT(*) AS attempts,
               SUM(CASE WHEN l.isCorrect < 0.5 THEN 1 ELSE 0 END) AS mistakes
        FROM sessions s
        JOIN logs l ON l.idSession = s.idSession
        JOIN cards c ON c.idCard = l.idCard
        WHERE s.completedAt BETWEEN ? AND ?
        GROUP BY c.idCard
        HAVING mistakes > 0
        ORDER BY mistakes DESC, attempts ASC, c.idCard
        LIMIT 3;
        ''',
        [startEpochMs, endEpochMs],
      );
      return rows.map((row) {
        final wrong = row['mistakes'] as int;
        final attempts = row['attempts'] as int;
        return WeakCardSummary(
          card: _readCard(row),
          wrongCount: wrong,
          accuracyPercent: ((attempts - wrong) * 100 / attempts).round(),
        );
      }).toList();
    } finally {
      deckDb.close();
    }
  }

  static String formatDateKey(DateTime date) => DeckPeriodStats.dateKey(date);

  Future<DeckItem> _loadDeckItem(String deckId) async {
    final mainDb = await _mainDbLoader.openDatabase(
      overrideDirectory: _overrideStorageDirectory,
    );

    try {
      final rows = mainDb.select(
        '''
        SELECT id, name, language, difficulty, description, activeTime, lastStudiedAt, createdAt, updatedAt
        FROM decks
        WHERE id = ?
        LIMIT 1;
      ''',
        [deckId],
      );

      if (rows.isEmpty) {
        throw StateError('Deck not found: $deckId');
      }

      final row = rows.first;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      return DeckItem(
        id: row['id'] as String,
        name: row['name'] as String,
        language: row['language'] as String,
        difficulty: row['difficulty'] as String,
        description: row['description'] as String?,
        activeTime: row['activeTime'] as int? ?? 0,
        lastStudiedAt: row['lastStudiedAt'] as int?,
        createdAt: row['createdAt'] as int? ?? nowMs,
        updatedAt: row['updatedAt'] as int? ?? nowMs,
      );
    } finally {
      mainDb.close();
    }
  }

  List<DeckCardItem> _queryCards(CommonDatabase deckDb) {
    final rows = deckDb.select('''
      SELECT idCard, defaultLanguage, translation, phoneticLang, additionalContext,
             reps, correctAnswer, finalScore, studyStatus
      FROM cards
      ORDER BY createdAt ASC, idCard ASC;
    ''');

    return rows.map(_readCard).toList();
  }

  DeckCardItem _readCard(Map<String, dynamic> row) {
    return DeckCardItem(
      idCard: row['idCard'] as String,
      defaultLanguage: row['defaultLanguage'] as String? ?? '',
      translation: row['translation'] as String? ?? '',
      phoneticLang: row['phoneticLang'] as String? ?? '',
      additionalContext: row['additionalContext'] as String? ?? '',
      reps: row['reps'] as int? ?? 0,
      correctAnswer: row['correctAnswer'] as int? ?? 0,
      finalScore: row['finalScore'] as int? ?? 0,
      studyStatus: CardStudyStatus.fromStorage(row['studyStatus'] as String?),
    );
  }

  int _calculateStreak(List<Map<String, dynamic>> statsRows, DateTime now) {
    if (statsRows.isEmpty) return 0;

    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    var streak = 0;
    DateTime? expectedDate;
    var started = false;

    for (final row in statsRows) {
      final cardsPracticed = row['cardsPracticed'] as int? ?? 0;
      final activeTime = row['totalActiveTime'] as int? ?? 0;
      if (cardsPracticed <= 0 && activeTime <= 0) continue;

      final dateStr = row['date'] as String?;
      if (dateStr == null) continue;
      final parsed = DateTime.tryParse(dateStr);
      if (parsed == null) continue;
      final normalized = DateTime(parsed.year, parsed.month, parsed.day);

      if (!started) {
        if (normalized == today) {
          started = true;
          streak++;
          expectedDate = yesterday;
        } else if (normalized == yesterday) {
          started = true;
          streak++;
          expectedDate = yesterday.subtract(const Duration(days: 1));
        } else if (normalized.isBefore(yesterday)) {
          break;
        }
      } else {
        if (expectedDate != null && normalized == expectedDate) {
          streak++;
          expectedDate = expectedDate.subtract(const Duration(days: 1));
        } else if (expectedDate != null && normalized.isBefore(expectedDate)) {
          break;
        }
      }
    }

    return streak;
  }

  int _calculateOverallAccuracy(
    List<Map<String, dynamic>> statsRows,
    List<DeckCardItem> cards,
  ) {
    var totalPracticed = 0;
    var totalCorrect = 0;
    for (final row in statsRows) {
      totalPracticed += row['cardsPracticed'] as int? ?? 0;
      totalCorrect += row['correctAnswer'] as int? ?? 0;
    }

    if (totalPracticed > 0) {
      return ((totalCorrect * 100) / totalPracticed).round().clamp(0, 100);
    }

    var cardReps = 0;
    var cardCorrect = 0;
    for (final card in cards) {
      cardReps += card.reps;
      cardCorrect += card.correctAnswer;
    }

    if (cardReps > 0) {
      return ((cardCorrect * 100) / cardReps).round().clamp(0, 100);
    }

    return 0;
  }

  List<WeakCardSummary> _queryWeakestCardsOverall(
    CommonDatabase deckDb,
    List<DeckCardItem> cards,
  ) {
    if (cards.isEmpty) return const [];

    final practiced = cards.where((c) => c.reps > 0).toList();
    if (practiced.isNotEmpty) {
      practiced.sort((a, b) {
        final wrongCmp = b.wrongCount.compareTo(a.wrongCount);
        if (wrongCmp != 0) return wrongCmp;
        return a.accuracyPercent.compareTo(b.accuracyPercent);
      });
      return practiced.take(3).map((card) {
        return WeakCardSummary(
          card: card,
          wrongCount: card.wrongCount,
          accuracyPercent: card.accuracyPercent,
        );
      }).toList();
    }

    // Fallback if no cards have been practiced yet: return first 3 cards with 0 stats
    return cards.take(3).map((card) {
      return WeakCardSummary(card: card, wrongCount: 0, accuracyPercent: 0);
    }).toList();
  }
}
