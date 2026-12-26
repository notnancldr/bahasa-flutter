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
  Future<void> importDeck(EuyDeck deck) => saveDeck(
    deck,
    mainLoader: _mainDbLoader,
    deckLoader: _deckDbLoader,
    directory: _overrideStorageDirectory,
  );
}
