import 'package:bahasa/core/storage/sqlite_platform.dart';

import 'dart:io';

import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/main_db_loader.dart';
import 'package:bahasa/features/decks/import_deck/domain/entities/euy_deck.dart';

/// Use one SQLite transaction so a failed card write also rolls back metadata.
Future<void> saveDeck(
  EuyDeck deck, {
  required MainDbLoader mainLoader,
  required DeckDbLoader deckLoader,
  Directory? directory,
  void Function()? beforeWrite,
  Map<String, String> audioPaths = const {},
  bool newOnly = false,
}) async {
  DeckDbLoader.validateId(deck.id);
  final cardIds = <String>{};
  for (final card in deck.listCards) {
    if (card.idCard.trim().isEmpty || !cardIds.add(card.idCard)) {
      throw const FormatException('Card IDs must be nonempty and unique.');
    }
  }

  final cards = await deckLoader.openDeckDatabase(
    deck.id,
    overrideDirectory: directory,
  );
  final String path;
  try {
    path = cards.select('PRAGMA database_list;').first['file'] as String;
  } finally {
    cards.close();
  }

  final db = await mainLoader.openDatabase(overrideDirectory: directory);
  final now = DateTime.now().millisecondsSinceEpoch;
  try {
    beforeWrite?.call();
    db.execute('ATTACH DATABASE ? AS target;', [path]);
    db.execute('BEGIN;');
    try {
      db.execute(
        '''
        ${newOnly ? 'INSERT' : 'INSERT OR REPLACE'} INTO decks (
          id, name, language, difficulty, description, rolePlay,
          explanationRolePlay, activeTime, lastStudiedAt, createdAt, updatedAt
        ) VALUES (?, ?, ?, ?, ?, ?, ?, 0, NULL, ?, ?);
      ''',
        [
          deck.id,
          deck.name,
          deck.language,
          deck.difficulty,
          deck.explanationRolePlay,
          deck.rolePlay,
          deck.explanationRolePlay,
          now,
          now,
        ],
      );
      final insert = db.prepare('''
        INSERT OR REPLACE INTO target.cards (
          idCard, defaultLanguage, translation, phoneticLang, audioPath,
          additionalContext, reps, correctAnswer, finalScore, createdAt, updatedAt
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
      ''');
      try {
        for (final card in deck.listCards) {
          insert.execute([
            card.idCard,
            card.defaultLanguage,
            card.translation,
            card.phoneticLang,
            audioPaths[card.idCard],
            card.additionalContext,
            card.reps,
            card.correctAnswer,
            card.finalScore,
            now,
            now,
          ]);
        }
      } finally {
        insert.close();
      }
      db.execute('COMMIT;');
    } catch (_) {
      db.execute('ROLLBACK;');
      rethrow;
    }
  } finally {
    db.close();
  }
  await flushStore();
}
