import 'dart:io';

import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/main_db_loader.dart';
import 'package:bahasa/features/decks/data/datasources/save_deck.dart';
import 'package:bahasa/features/decks/generate_deck/data/datasources/generate_deck_chunks.dart';
import 'package:bahasa/features/decks/generate_deck/data/datasources/local_gemma_deck_generator_datasource.dart';
import 'package:bahasa/features/decks/import_deck/data/models/euy_deck_model.dart';
import 'package:bahasa/features/login/data/services/model_download_service.dart';
import 'package:bahasa/features/login/domain/entities/ai_model_preference.dart';
import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';
import 'package:bahasa/features/settings/domain/repositories/settings_repository.dart';
import 'package:bahasa/features/settings/settings_dependencies.dart';

import '../../domain/entities/deck_generation_request.dart';
import '../../domain/entities/generated_deck_result.dart';
import '../../domain/repositories/generate_deck_repository.dart';

/// Generates a deck and records online usage only after a successful save.
class GenerateDeckRepositoryImpl implements GenerateDeckRepository {
  final MainDbLoader _mainDbLoader;
  final DeckDbLoader _deckDbLoader;
  final SettingsRepository _settingsRepository;
  final OnlineAiRepository _onlineAi;
  final LocalGemmaDeckGeneratorDataSource _localGemmaDataSource;
  final ModelDownloadService _downloadService;
  final Directory? _overrideStorageDirectory;

  GenerateDeckRepositoryImpl({
    MainDbLoader? mainDbLoader,
    DeckDbLoader? deckDbLoader,
    SettingsRepository? settingsRepository,
    OnlineAiRepository? onlineAi,
    LocalGemmaDeckGeneratorDataSource? localGemmaDataSource,
    ModelDownloadService? downloadService,
    this._overrideStorageDirectory,
  }) : _mainDbLoader = mainDbLoader ?? const MainDbLoader(),
       _deckDbLoader = deckDbLoader ?? const DeckDbLoader(),
       _settingsRepository =
           settingsRepository ??
           SettingsDependencies.createSettingsRepository(),
       _onlineAi = onlineAi ?? SettingsDependencies.onlineAi,
       _localGemmaDataSource =
           localGemmaDataSource ?? const LocalGemmaDeckGeneratorDataSource(),
       _downloadService = downloadService ?? ModelDownloadService();

  @override
  Future<GeneratedDeckResult> generateDeck(
    DeckGenerationRequest request, {
    void Function(int collected, int total)? onProgress,
  }) async {
    try {
      final aiMode = await _settingsRepository.getAiModelPreference();

      if (aiMode == AiModelType.disabled) {
        return GeneratedDeckResult.failure(
          'Select an AI model in Settings first.',
        );
      }
      if (aiMode == AiModelType.local) {
        final modelPath = await _downloadService.getModelPathIfAvailable();
        if (modelPath == null) {
          return GeneratedDeckResult.failure(
            'Local AI model is not ready. Download it in Settings first.',
          );
        }

        final deck = await _localGemmaDataSource.generateDeck(
          request: request,
          modelPath: modelPath,
          onProgress: onProgress,
        );
        return await _save(deck);
      }

      if (!await _settingsRepository.canGenerateOnlineDeckToday()) {
        return GeneratedDeckResult.failure(
          'Batas pembuatan deck online tercapai (maksimum 1 deck per hari).',
          AiFailure.dailyLimit,
        );
      }
      await _onlineAi.initialize();
      final reviewed = request.reviewed;
      if (reviewed == null || reviewed != _onlineAi.active) {
        throw AiFailure.setup;
      }
      return await _onlineAi.run(reviewed, (generate, check) async {
        final size = reviewed.model.cardsPerChunk;
        AiFailure? warning;
        final deck = await generateDeckChunks(
          request: request,
          totalChunks: 100 ~/ size,
          cardsPerChunk: size,
          retryDelay: Duration.zero,
          generate: generate,
          onProgress: onProgress,
          onPartialFailure: (error) {
            if (error == AiFailure.cancelled) throw AiFailure.cancelled;
            warning = error is AiFailure ? error : AiFailure.invalidOutput;
          },
        );
        check();
        return _save(deck, online: true, warning: warning, check: check);
      });
    } on AiFailure catch (issue) {
      return GeneratedDeckResult.failure('Online AI request stopped.', issue);
    } on FormatException {
      return GeneratedDeckResult.failure(
        'Invalid deck output.',
        request.reviewed == null ? null : AiFailure.invalidOutput,
      );
    } catch (_) {
      return GeneratedDeckResult.failure(
        'Could not generate the deck. Please try again.',
        request.reviewed == null ? null : AiFailure.uncertain,
      );
    }
  }

  Future<GeneratedDeckResult> _save(
    EuyDeckModel deck, {
    bool online = false,
    AiFailure? warning,
    void Function()? check,
  }) async {
    await saveDeck(
      deck,
      mainLoader: _mainDbLoader,
      deckLoader: _deckDbLoader,
      directory: _overrideStorageDirectory,
      beforeWrite: check,
    );
    if (online) await _settingsRepository.recordOnlineDeckGeneration();
    return GeneratedDeckResult(
      deckId: deck.id,
      name: deck.name,
      cardCount: deck.listCards.length,
      partial: online && deck.listCards.length < 100,
      issue: warning,
    );
  }
}
