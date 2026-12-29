import 'package:bahasa/core/utils/random_char.dart';
import 'package:bahasa/features/voice/voice_catalog.dart';
import 'package:bahasa/features/voice/clips.dart';
import 'package:bahasa/features/voice/euy_audio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'dart:io';

import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/main_db_loader.dart';
import 'package:bahasa/features/decks/data/datasources/save_deck.dart';

import '../../domain/entities/euy_deck.dart';
import '../../domain/entities/euy_file_property.dart';
import '../../domain/entities/euy_validation_result.dart';
import '../../domain/repositories/import_deck_repository.dart';
import '../datasources/euy_file_data_source.dart';

/// Implementation of [ImportDeckRepository] integrating file reading and SQLite storage.
class ImportDeckRepositoryImpl implements ImportDeckRepository {
  final EuyFileDataSource _fileDataSource;
  final MainDbLoader _mainDbLoader;
  final DeckDbLoader _deckDbLoader;
  final Directory? _overrideStorageDirectory;

  const ImportDeckRepositoryImpl({
    EuyFileDataSource? fileDataSource,
    MainDbLoader? mainDbLoader,
    DeckDbLoader? deckDbLoader,
    this._overrideStorageDirectory,
  }) : _fileDataSource = fileDataSource ?? const EuyFileDataSourceImpl(),
       _mainDbLoader = mainDbLoader ?? const MainDbLoader(),
       _deckDbLoader = deckDbLoader ?? const DeckDbLoader();

  @override
  Future<String?> pickEuyFile() async {
    return _fileDataSource.pickEuyFile();
  }

  @override
  Future<EuyFileProperty> getFileProperty(String filePath) async {
    final name = filePath.split(kIsWeb ? '/' : Platform.pathSeparator).last;
    final size = await _fileDataSource.getFileSizeFormatted(filePath);
    return EuyFileProperty(path: filePath, name: name, sizeFormatted: size);
  }

  @override
  Future<EuyValidationResult> validateFile(String filePath) async {
    try {
      final size = await _fileDataSource.getFileSizeFormatted(filePath);
      final deckModel = await _fileDataSource.readEuyFile(filePath);
      return EuyValidationResult.valid(
        deck: deckModel,
        fileSizeFormatted: size,
      );
    } catch (e) {
      return EuyValidationResult.invalid(errorMessage: e.toString());
    }
  }

  @override
  Future<void> importDeck(EuyDeck deck) async {
    final root = _overrideStorageDirectory;
    final db = await _mainDbLoader.openDatabase(overrideDirectory: root);
    try {
      if (db.select('SELECT id FROM decks WHERE id=?', [deck.id]).isNotEmpty) {
        throw DuplicateDeck();
      }
    } finally {
      db.close();
    }
    if (deck.listCards.map((c) => c.idCard).toSet().length !=
            deck.listCards.length ||
        deck.listCards.any((c) => c.idCard.trim().isEmpty)) {
      throw const FormatException();
    }
    final paths = <String, String>{};
    Directory? staging;
    bool published = false;
    Clips? clips;
    try {
      if (deck.invalidAudioVersion ||
          deck.listCards.any((c) => c.audio != null)) {
        if (kIsWeb) throw InvalidAudio();
        final base = root ?? await voiceRoot();
        staging = await Directory('${base.path}/import-${randomChar(20)}.part')
            .create(recursive: true);
        final pending = await Clips.open(deck.id, root: staging);
        paths.addAll(await stageAudio(deck, pending));
        if (paths.isNotEmpty) {
          clips = await Clips.open(deck.id, root: base);
          await clips.dir.parent.create(recursive: true);
          if (await clips.dir.exists()) throw DuplicateDeck();
          await pending.dir.rename(clips.dir.path);
          published = true;
        }
      }
      await saveDeck(
        deck,
        mainLoader: _mainDbLoader,
        deckLoader: _deckDbLoader,
        directory: root,
        audioPaths: paths,
        newOnly: true,
      );
    } catch (_) {
      if (published &&
          clips != null &&
          await deckInfo(deck.id, directory: root) == null) {
        await clips.dir.delete(recursive: true);
      }
      rethrow;
    } finally {
      if (staging != null && await staging.exists()) {
        await staging.delete(recursive: true);
      }
    }
  }
}
