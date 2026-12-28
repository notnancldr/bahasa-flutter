import 'dart:io';

import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/main_db_loader.dart';
import 'package:bahasa/features/decks/deck_details/data/datasources/deck_details_local_data_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;
  late MainDbLoader mainDbLoader;
  late DeckDbLoader deckDbLoader;
  late DeckDetailsLocalDataSourceImpl dataSource;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('deck_details_ds_test_');
    mainDbLoader = MainDbLoader(() async => tempDir);
    deckDbLoader = DeckDbLoader(() async => tempDir);
    dataSource = DeckDetailsLocalDataSourceImpl(
      mainDbLoader: mainDbLoader,
      deckDbLoader: deckDbLoader,
      overrideStorageDirectory: tempDir,
    );
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('getDeckDetails and getDeckProgress compute streak, accuracy, and top 3 weakest cards', () async {
    const deckId = 'deck_ja_1';
    final now = DateTime(2026, 10, 16, 12, 0);
    final todayKey = DeckDetailsLocalDataSourceImpl.formatDateKey(now);
    final yesterdayKey = DeckDetailsLocalDataSourceImpl.formatDateKey(
      now.subtract(const Duration(days: 1)),
    );

    final mainDb = await mainDbLoader.openDatabase(overrideDirectory: tempDir);
    try {
      mainDb.execute(
        '''
          INSERT INTO decks (
            id, name, language, difficulty, description, activeTime,
            lastStudiedAt, createdAt, updatedAt
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
        ''',
        [
          deckId,
          'Kosakata Bahasa Jepang',
          'ja',
          'intermediate',
          'Fokus sapaan harian',
          180000,
          now.millisecondsSinceEpoch,
          now.millisecondsSinceEpoch,
          now.millisecondsSinceEpoch,
        ],
      );
    } finally {
      mainDb.close();
    }

    final deckDb = await deckDbLoader.openDeckDatabase(
      deckId,
      overrideDirectory: tempDir,
    );
    try {
      // Insert 4 cards with varying accuracy
      final cards = [
        [
          'c1',
          'Halo',
          'Konnichiwa',
          '/kon.ni.tɕi.wa/',
          'Sapaan siang',
          5,
          1,
          20,
        ],
        [
          'c2',
          'Terima kasih',
          'Arigatou',
          '/a.ɾi.ɡa.toː/',
          'Ungkapan syukur',
          5,
          2,
          40,
        ],
        ['c3', 'Selamat pagi', 'Ohayou', '/o.ha.joː/', 'Sapaan pagi', 5, 3, 60],
        [
          'c4',
          'Selamat malam',
          'Konbanwa',
          '/kom.baɰ̃.wa/',
          'Sapaan malam',
          5,
          5,
          100,
        ],
      ];
      for (final c in cards) {
        deckDb.execute(
          '''
            INSERT INTO cards (
              idCard, defaultLanguage, translation, phoneticLang,
              additionalContext, reps, correctAnswer, finalScore, createdAt, updatedAt
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
          ''',
          [...c, now.millisecondsSinceEpoch, now.millisecondsSinceEpoch],
        );
      }

      // Insert 2 consecutive days into daily_deck_stats
      deckDb.execute(
        '''
          INSERT INTO daily_deck_stats (
            date, totalActiveTime, cardsPracticed, correctAnswer, accuracyRate
          ) VALUES (?, ?, ?, ?, ?), (?, ?, ?, ?, ?);
        ''',
        [todayKey, 120000, 10, 8, 80.0, yesterdayKey, 60000, 10, 6, 60.0],
      );
    } finally {
      deckDb.close();
    }

    final details = await dataSource.getDeckDetails(deckId);
    expect(details.deck.name, equals('Kosakata Bahasa Jepang'));
    expect(details.cards.length, equals(4));
    expect(details.accuracyPercent, equals(70));

    final progress = await dataSource.getDeckProgress(
      deckId,
      referenceDate: now,
    );
    expect(progress.streakCount, equals(2));
    expect(progress.overallAccuracyPercent, equals(70));
    expect(progress.thisMonthAccuracyPercent, equals(70));
    expect(progress.thisMonthActiveMinutes, equals(3));
    expect(progress.overallWeakestCards.length, equals(3));
    expect(
      progress.overallWeakestCards.first.card.translation,
      equals('Konnichiwa'),
    );
    expect(progress.overallWeakestCards.first.wrongCount, equals(4));
  });

  test(
    'period cards follow the completed session and exclude other dates',
    () async {
      const deckId = 'local-cards';
      final db = await deckDbLoader.openDeckDatabase(
        deckId,
        overrideDirectory: tempDir,
      );
      final start = DateTime(2026, 10, 16).millisecondsSinceEpoch;
      final next = DateTime(2026, 10, 17).millisecondsSinceEpoch;
      try {
        db.execute('''
        INSERT INTO cards (idCard, defaultLanguage, translation, reps, correctAnswer, createdAt, updatedAt)
        VALUES ('a', 'Pagi', 'Morning', 5, 3, 1, 1), ('b', 'Malam', 'Night', 6, 1, 1, 1);
      ''');
        db.execute(
          '''
        INSERT INTO sessions (idSession, gameType, startedAt, completedAt)
        VALUES ('first', 'quiz', ?, ?), ('second', 'quiz', ?, ?), ('later', 'quiz', ?, ?),
               ('pending', 'quiz', ?, NULL);
      ''',
          [start - 1000, start, start + 1, next - 1, next - 100, next, start],
        );
        db.execute(
          '''
        INSERT INTO logs (idLog, idSession, idCard, questionType, isCorrect, timeSpent, timestamp)
        VALUES ('1', 'first', 'a', 'quiz', 0, 10, ?),
               ('2', 'second', 'a', 'quiz', 1, 10, ?),
               ('3', 'second', 'b', 'quiz', 1, 10, ?),
               ('4', 'later', 'b', 'quiz', 0, 10, ?),
               ('5', 'pending', 'b', 'quiz', 0, 10, ?);
      ''',
          [start - 1, start + 1, start + 2, next - 1, start + 3],
        );
      } finally {
        db.close();
      }

      final cards = await dataSource.getWeakestCardsForRange(
        deckId,
        startEpochMs: start,
        endEpochMs: next - 1,
      );
      expect(cards.single.card.idCard, 'a');
      expect(cards.single.wrongCount, 1);
      expect(cards.single.accuracyPercent, 50);
      expect(
        await dataSource.getWeakestCardsForRange(
          deckId,
          startEpochMs: 0,
          endEpochMs: start - 1,
        ),
        isEmpty,
      );
    },
  );
}
