import 'dart:io';

import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/main_db_loader.dart';
import 'package:bahasa/features/decks/deck_details/domain/entities/deck_card_item.dart';
import 'package:bahasa/features/decks/study/data/datasources/study_local_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

void main() {
  late Directory tempDir;
  late MainDbLoader mainDbLoader;
  late DeckDbLoader deckDbLoader;
  late StudyLocalDataSourceImpl studyDataSource;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('study_ds_test_');
    mainDbLoader = MainDbLoader(() async => tempDir);
    deckDbLoader = DeckDbLoader(() async => tempDir);
    studyDataSource = StudyLocalDataSourceImpl(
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

  test('startSession, recordAnswer, and completeSession persist to sessions, logs, cards, daily_deck_stats, and basa.sqlite', () async {
    const deckId = 'deck_study_1';
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final mainDb = await mainDbLoader.openDatabase(overrideDirectory: tempDir);
    try {
      mainDb.execute(
        '''
          INSERT INTO decks (
            id, name, language, difficulty, activeTime, createdAt, updatedAt
          ) VALUES (?, ?, ?, ?, 0, ?, ?);
        ''',
        [deckId, 'Japanese 101', 'ja', 'beginner', nowMs, nowMs],
      );
    } finally {
      mainDb.close();
    }

    final deckDb = await deckDbLoader.openDeckDatabase(
      deckId,
      overrideDirectory: tempDir,
    );
    try {
      deckDb.execute(
        '''
          INSERT INTO cards (
            idCard, defaultLanguage, translation, phoneticLang,
            additionalContext, reps, correctAnswer, finalScore, createdAt, updatedAt
          ) VALUES
            ('c1', 'Halo', 'Konnichiwa', '/kon/', 'Sapaan', 0, 0, 0, ?, ?),
            ('c2', 'Selamat tinggal', 'Sayounara', '/sa/', 'Pisah', 0, 0, 0, ?, ?);
        ''',
        [nowMs, nowMs, nowMs, nowMs],
      );
    } finally {
      deckDb.close();
    }

    final statusDb = await deckDbLoader.openDeckDatabase(
      deckId,
      overrideDirectory: tempDir,
    );
    try {
      statusDb.execute("UPDATE cards SET studyStatus = 'learning';");
    } finally {
      statusDb.close();
    }
    final sessionCards = await studyDataSource.getSessionCards(
      deckId,
      gameType: 'quiz',
    );
    expect(sessionCards.length, equals(2));

    final sessionId = await studyDataSource.startSession(
      deckId: deckId,
      gameType: 'quiz',
      totalQuestions: 2,
    );

    await studyDataSource.recordAnswer(
      deckId: deckId,
      sessionId: sessionId,
      cardId: 'c1',
      questionType: 'translating',
      isCorrect: true,
      timeSpentMs: 1500,
    );
    await studyDataSource.recordAnswer(
      deckId: deckId,
      sessionId: sessionId,
      cardId: 'c2',
      questionType: 'writing',
      isCorrect: false,
      timeSpentMs: 2200,
    );

    final result = await studyDataSource.completeSession(
      deckId: deckId,
      sessionId: sessionId,
      gameType: 'quiz',
      startedAtMs: nowMs - 5000,
      outcomes: const [true, false],
    );

    expect(result.correctCount, equals(1));
    expect(result.wrongCount, equals(1));
    expect(result.totalQuestions, equals(2));

    // Verify updated card stats
    final updatedCards = await studyDataSource.getAllDeckCards(deckId);
    final c1 = updatedCards.firstWhere((c) => c.idCard == 'c1');
    final c2 = updatedCards.firstWhere((c) => c.idCard == 'c2');
    expect(c1.reps, equals(1));
    expect(c1.correctAnswer, equals(1));
    expect(c1.finalScore, equals(100));
    expect(c2.reps, equals(1));
    expect(c2.correctAnswer, equals(0));
    expect(c2.finalScore, equals(0));

    // Verify global_daily_activity in basa.sqlite
    final checkMainDb = await mainDbLoader.openDatabase(
      overrideDirectory: tempDir,
    );
    try {
      final globalRows = checkMainDb.select(
        'SELECT cardsReviewed, decksStudied FROM global_daily_activity;',
      );
      expect(globalRows.length, equals(1));
      expect(globalRows.first['cardsReviewed'], equals(2));
      expect(globalRows.first['decksStudied'], equals(1));
    } finally {
      checkMainDb.close();
    }
  });

  test(
    'Flashcard selects new cards and Quiz uses a 70/30 eligible pool',
    () async {
      const deckId = 'study_pool';
      final db = await deckDbLoader.openDeckDatabase(
        deckId,
        overrideDirectory: tempDir,
      );
      try {
        for (var i = 0; i < 17; i++) {
          final status = i < 7
              ? 'learning'
              : i < 15
              ? 'mastered'
              : 'new';
          db.execute(
            '''
          INSERT INTO cards (
            idCard, defaultLanguage, translation, reps, correctAnswer,
            finalScore, createdAt, updatedAt, studyStatus
          ) VALUES (?, ?, ?, ?, ?, ?, 1, 1, ?);
          ''',
            [
              'c$i',
              'Meaning $i',
              'Word $i',
              i < 7 ? 5 : 0,
              i < 7 ? 2 : 0,
              i < 7 ? 40 : 0,
              status,
            ],
          );
        }
      } finally {
        db.close();
      }

      final flashcards = await studyDataSource.getSessionCards(
        deckId,
        gameType: 'flashcard',
      );
      expect(flashcards.map((card) => card.idCard).toSet(), {'c15', 'c16'});

      final quiz = await studyDataSource.getSessionCards(
        deckId,
        gameType: 'quiz',
      );
      expect(quiz, hasLength(10));
      expect(
        quiz.where((card) => card.studyStatus == CardStudyStatus.learning),
        hasLength(7),
      );
      expect(
        quiz.where((card) => card.studyStatus == CardStudyStatus.mastered),
        hasLength(3),
      );
      expect(
        quiz.any((card) => card.studyStatus == CardStudyStatus.newCard),
        isFalse,
      );

      expect(
        await studyDataSource.getSessionCards(
          deckId,
          gameType: 'quiz',
          cardIds: const ['c15', 'c16'],
        ),
        isEmpty,
      );
      await studyDataSource.markCardsLearning(deckId, const ['c15', 'c16']);
      final bypassBatch = await studyDataSource.getSessionCards(
        deckId,
        gameType: 'quiz',
        cardIds: const ['c15', 'c16'],
      );
      expect(bypassBatch.map((card) => card.idCard).toSet(), {'c15', 'c16'});
    },
  );

  test(
    'old per-deck databases migrate and backfill completed study history',
    () async {
      const deckId = 'legacy_status';
      final path = await deckDbLoader.databasePath(
        deckId,
        overrideDirectory: tempDir,
      );
      final legacy = sqlite3.sqlite3.open(path);
      try {
        legacy.execute('''
        CREATE TABLE cards (
          idCard TEXT PRIMARY KEY, defaultLanguage TEXT NOT NULL,
          translation TEXT NOT NULL, phoneticLang TEXT, additionalContext TEXT,
          reps INTEGER NOT NULL DEFAULT 0, correctAnswer INTEGER NOT NULL DEFAULT 0,
          finalScore INTEGER NOT NULL DEFAULT 0, createdAt INTEGER NOT NULL,
          updatedAt INTEGER NOT NULL
        );
        CREATE TABLE sessions (
          idSession TEXT PRIMARY KEY, gameType TEXT NOT NULL, startedAt INTEGER NOT NULL,
          completedAt INTEGER, totalQuestions INTEGER NOT NULL DEFAULT 10,
          correctCount INTEGER NOT NULL DEFAULT 0, finalScore REAL NOT NULL DEFAULT 0,
          duration INTEGER NOT NULL DEFAULT 0
        );
        CREATE TABLE logs (
          idLog TEXT PRIMARY KEY, idSession TEXT NOT NULL, idCard TEXT NOT NULL,
          questionType TEXT NOT NULL, isCorrect REAL NOT NULL,
          timeSpent INTEGER NOT NULL, timestamp INTEGER NOT NULL
        );
        INSERT INTO cards (idCard, defaultLanguage, translation, createdAt, updatedAt)
        VALUES ('flash', 'Arti', 'Flash', 1, 1),
               ('mastered', 'Arti', 'Mastered', 1, 1),
               ('new', 'Arti', 'New', 1, 1);
        INSERT INTO sessions (idSession, gameType, startedAt, completedAt)
        VALUES ('f1', 'flashcard', 1, 2),
               ('q1', 'quiz', 1, 2), ('q2', 'quiz', 3, 4),
               ('q3', 'quiz', 5, NULL);
        INSERT INTO logs (idLog, idSession, idCard, questionType, isCorrect, timeSpent, timestamp)
        VALUES ('lf', 'f1', 'flash', 'flashcard', 0, 1, 2),
               ('lm1', 'q1', 'mastered', 'translating', 1, 1, 2),
               ('lm2', 'q2', 'mastered', 'writing', 1, 1, 4),
               ('lm3', 'q3', 'new', 'context', 1, 1, 5);
      ''');
      } finally {
        legacy.close();
      }

      final migrated = await studyDataSource.getAllDeckCards(deckId);
      expect(
        {for (final card in migrated) card.idCard: card.studyStatus},
        {
          'flash': CardStudyStatus.learning,
          'mastered': CardStudyStatus.mastered,
          'new': CardStudyStatus.newCard,
        },
      );
      final reopened = await studyDataSource.getAllDeckCards(deckId);
      expect(reopened, hasLength(3));
    },
  );

  test(
    'completing Flashcard advances status; two completed Quiz wins master it',
    () async {
      const deckId = 'status_flow';
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final mainDb = await mainDbLoader.openDatabase(
        overrideDirectory: tempDir,
      );
      try {
        mainDb.execute(
          '''
        INSERT INTO decks (id, name, language, difficulty, activeTime, createdAt, updatedAt)
        VALUES (?, 'Deck', 'ja', 'beginner', 0, ?, ?);
        ''',
          [deckId, nowMs, nowMs],
        );
      } finally {
        mainDb.close();
      }
      final db = await deckDbLoader.openDeckDatabase(
        deckId,
        overrideDirectory: tempDir,
      );
      try {
        db.execute(
          '''
        INSERT INTO cards (idCard, defaultLanguage, translation, createdAt, updatedAt)
        VALUES ('c1', 'Meaning', 'Word', ?, ?);
      ''',
          [nowMs, nowMs],
        );
      } finally {
        db.close();
      }

      final flashSession = await studyDataSource.startSession(
        deckId: deckId,
        gameType: 'flashcard',
        totalQuestions: 1,
      );
      await studyDataSource.recordAnswer(
        deckId: deckId,
        sessionId: flashSession,
        cardId: 'c1',
        questionType: 'flashcard',
        isCorrect: false,
        timeSpentMs: 10,
      );
      await studyDataSource.completeSession(
        deckId: deckId,
        sessionId: flashSession,
        gameType: 'flashcard',
        startedAtMs: nowMs,
        outcomes: const [false],
      );
      expect(
        (await studyDataSource.getAllDeckCards(deckId)).single.studyStatus,
        CardStudyStatus.learning,
      );

      for (var attempt = 0; attempt < 2; attempt++) {
        final session = await studyDataSource.startSession(
          deckId: deckId,
          gameType: 'quiz',
          totalQuestions: 1,
        );
        await studyDataSource.recordAnswer(
          deckId: deckId,
          sessionId: session,
          cardId: 'c1',
          questionType: 'translating',
          isCorrect: true,
          timeSpentMs: 10,
        );
        await studyDataSource.completeSession(
          deckId: deckId,
          sessionId: session,
          gameType: 'quiz',
          startedAtMs: nowMs,
          outcomes: const [true],
        );
        final status = (await studyDataSource.getAllDeckCards(deckId))
            .single
            .studyStatus;
        expect(
          status,
          attempt == 0 ? CardStudyStatus.learning : CardStudyStatus.mastered,
        );
      }
    },
  );
}
