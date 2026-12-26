import 'dart:io';

import 'package:bahasa/core/constants/gemini_config.dart';
import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/main_db_loader.dart';
import 'package:bahasa/features/decks/data/datasources/save_deck.dart';
import 'package:bahasa/features/decks/generate_deck/data/datasources/gemini_deck_generator_datasource.dart';
import 'package:bahasa/features/decks/generate_deck/data/datasources/local_gemma_deck_generator_datasource.dart';
import 'package:bahasa/features/decks/import_deck/data/models/euy_deck_model.dart';
import 'package:bahasa/features/login/domain/entities/ai_model_preference.dart';
import 'package:bahasa/features/login/data/services/model_download_service.dart';
import 'package:bahasa/features/settings/domain/repositories/settings_repository.dart';
import 'package:bahasa/features/settings/settings_dependencies.dart';

import '../../domain/entities/deck_generation_request.dart';
import '../../domain/entities/generated_deck_result.dart';
import '../../domain/repositories/generate_deck_repository.dart';

/// Implementation of [GenerateDeckRepository] calling real AI models
/// (Online Gemini or Local Gemma) and persisting results to SQLite databases.
class GenerateDeckRepositoryImpl implements GenerateDeckRepository {
  final MainDbLoader _mainDbLoader;
  final DeckDbLoader _deckDbLoader;
  final SettingsRepository _settingsRepository;
  final GeminiDeckGeneratorDataSource _geminiDataSource;
  final LocalGemmaDeckGeneratorDataSource _localGemmaDataSource;
  final ModelDownloadService _downloadService;
  final Directory? _overrideStorageDirectory;

  GenerateDeckRepositoryImpl({
    MainDbLoader? mainDbLoader,
    DeckDbLoader? deckDbLoader,
    SettingsRepository? settingsRepository,
    GeminiDeckGeneratorDataSource? geminiDataSource,
    LocalGemmaDeckGeneratorDataSource? localGemmaDataSource,
    ModelDownloadService? downloadService,
    this._overrideStorageDirectory,
  }) : _mainDbLoader = mainDbLoader ?? const MainDbLoader(),
       _deckDbLoader = deckDbLoader ?? const DeckDbLoader(),
       _settingsRepository =
           settingsRepository ??
           SettingsDependencies.createSettingsRepository(),
       _geminiDataSource =
           geminiDataSource ?? const GeminiDeckGeneratorDataSource(),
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
      final EuyDeckModel deck;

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

        deck = await _localGemmaDataSource.generateDeck(
          request: request,
          modelPath: modelPath,
          onProgress: onProgress,
        );
      } else {
        // Enforce online deck generation daily limit (maximum 1 deck per day)
        final canGenerate = await _settingsRepository
            .canGenerateOnlineDeckToday();
        if (!canGenerate) {
          return GeneratedDeckResult.failure(
            'Batas pembuatan deck online tercapai (maksimum 1 deck per hari). Silakan gunakan AI Lokal atau coba lagi besok.',
          );
        }

        final apiKey = GeminiConfig.debugApiKey;
        if (apiKey == null) {
          return GeneratedDeckResult.failure(
            'Online AI is unavailable. Please use the local model.',
          );
        }

        deck = await _geminiDataSource.generateDeck(
          request: request,
          apiKey: apiKey,
          onProgress: onProgress,
        );
      }

      await saveDeck(
        deck,
        mainLoader: _mainDbLoader,
        deckLoader: _deckDbLoader,
        directory: _overrideStorageDirectory,
      );

      if (aiMode == AiModelType.online) {
        await _settingsRepository.recordOnlineDeckGeneration();
      }

      return GeneratedDeckResult(
        deckId: deck.id,
        name: deck.name,
        cardCount: deck.listCards.length,
        isSuccess: true,
      );
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('Failed host lookup') ||
          msg.contains('SocketException') ||
          msg.contains('ClientException')) {
        return GeneratedDeckResult.failure(
          'Tidak ada koneksi internet. Silakan periksa koneksi Wi-Fi/Data seluler Anda atau gunakan AI Lokal (Offline) di Settings.',
        );
      }
      return GeneratedDeckResult.failure(
        'Could not generate the deck. Please try again.',
      );
    }
  }
}
