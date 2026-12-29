import 'package:bahasa/core/storage/sqlite_platform.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/common.dart';

/// Database loader utility for per-deck databases (`decks/deck_<uuid>.sqlite`).
///
/// Responsible for opening isolated SQLite database files per deck and
/// creating the required tables (`cards`, `sessions`, `logs`, and `daily_deck_stats`)
/// as defined in the storage specifications.
class DeckDbLoader {
  /// Subdirectory under the app storage root where isolated deck databases reside.
  static const String decksSubdirectory = 'decks';

  final Future<Directory> Function()? _storageDirProvider;

  /// Creates a [DeckDbLoader] instance with an optional custom [storageDirProvider].
  const DeckDbLoader([this._storageDirProvider]);

  /// Resolves the storage root directory for application databases.
  Future<Directory> getStorageDirectory() async {
    return _storageDirProvider != null
        ? await _storageDirProvider()
        : await getApplicationDocumentsDirectory();
  }

  /// Resolves the directory housing deck databases, creating it if necessary.
  Future<Directory> getDecksDirectory({Directory? overrideDirectory}) async {
    final rootDir = overrideDirectory ?? await getStorageDirectory();
    final decksDir = Directory('${rootDir.path}/$decksSubdirectory');
    if (await FileSystemEntity.isLink(decksDir.path)) {
      throw const FileSystemException('Invalid deck storage directory.');
    }
    if (!await decksDir.exists()) {
      await decksDir.create(recursive: true);
    }
    return decksDir;
  }

  /// Generates the database filename for a given [deckId].
  static final _id = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

  static void validateId(Object? value) {
    if (value is! String || !_id.hasMatch(value)) {
      throw const FormatException('Invalid deck ID.');
    }
  }

  static String formatDatabaseFileName(String deckId) {
    validateId(deckId);
    return 'deck_$deckId.sqlite';
  }

  /// Opens the SQLite database connection for [deckId] and initializes its schema.
  Future<CommonDatabase> openDeckDatabase(
    String deckId, {
    Directory? overrideDirectory,
  }) async {
    final path = await databasePath(
      deckId,
      overrideDirectory: overrideDirectory,
    );
    final db = await openStore(path);
    try {
      initializeSchema(db);
      return db;
    } catch (_) {
      db.close();
      rethrow;
    }
  }

  Future<String> databasePath(
    String deckId, {
    Directory? overrideDirectory,
  }) async {
    final name = formatDatabaseFileName(deckId);
    if (kIsWeb) return '/$name';
    final decksDir = await getDecksDirectory(
      overrideDirectory: overrideDirectory,
    );
    return '${decksDir.path}/$name';
  }

  /// Initializes and migrates the per-deck SQLite schema.
  static void initializeSchema(CommonDatabase db) {
    db.execute('PRAGMA foreign_keys = ON;');

    // Table: cards
    db.execute('''
      CREATE TABLE IF NOT EXISTS cards (
        idCard TEXT PRIMARY KEY,
        defaultLanguage TEXT NOT NULL,
        translation TEXT NOT NULL,
        phoneticLang TEXT,
        audioPath TEXT,
        additionalContext TEXT,
        reps INTEGER NOT NULL DEFAULT 0,
        correctAnswer INTEGER NOT NULL DEFAULT 0,
        finalScore INTEGER NOT NULL DEFAULT 0,
        studyStatus TEXT NOT NULL DEFAULT 'new',
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL
      );
    ''');

    final cardColumns = db.select('PRAGMA table_info(cards);');
    if (!cardColumns.any((row) => row['name'] == 'audioPath')) {
      db.execute('ALTER TABLE cards ADD COLUMN audioPath TEXT;');
    }
    db.execute('''
      CREATE TRIGGER IF NOT EXISTS clear_outdated_clip
      AFTER UPDATE OF translation ON cards
      WHEN NEW.translation != OLD.translation AND NEW.audioPath IS NOT NULL
      BEGIN
        UPDATE cards SET audioPath = NULL WHERE idCard = NEW.idCard;
      END;
    ''');
    if (!cardColumns.any((row) => row['name'] == 'studyStatus')) {
      db.execute(
        "ALTER TABLE cards ADD COLUMN studyStatus TEXT NOT NULL DEFAULT 'new';",
      );
    }

    // Table: sessions
    db.execute('''
      CREATE TABLE IF NOT EXISTS sessions (
        idSession TEXT PRIMARY KEY,
        gameType TEXT NOT NULL,
        startedAt INTEGER NOT NULL,
        completedAt INTEGER,
        totalQuestions INTEGER NOT NULL DEFAULT 10,
        correctCount INTEGER NOT NULL DEFAULT 0,
        finalScore REAL NOT NULL DEFAULT 0.0,
        duration INTEGER NOT NULL DEFAULT 0
      );
    ''');

    // Table: logs
    db.execute('''
      CREATE TABLE IF NOT EXISTS logs (
        idLog TEXT PRIMARY KEY,
        idSession TEXT NOT NULL,
        idCard TEXT NOT NULL,
        questionType TEXT NOT NULL,
        isCorrect REAL NOT NULL,
        timeSpent INTEGER NOT NULL,
        timestamp INTEGER NOT NULL,
        FOREIGN KEY (idSession) REFERENCES sessions(idSession) ON DELETE CASCADE,
        FOREIGN KEY (idCard) REFERENCES cards(idCard) ON DELETE CASCADE
      );
    ''');

    // Backfill learning stages from completed legacy sessions.
    db.execute("""
      UPDATE cards
      SET studyStatus = 'learning'
      WHERE studyStatus = 'new'
        AND EXISTS (
          SELECT 1
          FROM logs l
          JOIN sessions s ON s.idSession = l.idSession
          WHERE l.idCard = cards.idCard
            AND l.questionType = 'flashcard'
            AND s.gameType = 'flashcard'
            AND s.completedAt IS NOT NULL
        );
    """);
    db.execute("""
      UPDATE cards
      SET studyStatus = 'mastered'
      WHERE studyStatus != 'mastered'
        AND (
          SELECT COUNT(DISTINCT l.idSession)
          FROM logs l
          JOIN sessions s ON s.idSession = l.idSession
          WHERE l.idCard = cards.idCard
            AND s.gameType = 'quiz'
            AND s.completedAt IS NOT NULL
            AND l.isCorrect >= 0.5
        ) >= 2;
    """);

    // Table: daily_deck_stats
    db.execute('''
      CREATE TABLE IF NOT EXISTS daily_deck_stats (
        date TEXT PRIMARY KEY,
        totalActiveTime INTEGER NOT NULL DEFAULT 0,
        cardsPracticed INTEGER NOT NULL DEFAULT 0,
        correctAnswer INTEGER NOT NULL DEFAULT 0,
        accuracyRate REAL NOT NULL DEFAULT 0.0
      );
    ''');
  }
}
