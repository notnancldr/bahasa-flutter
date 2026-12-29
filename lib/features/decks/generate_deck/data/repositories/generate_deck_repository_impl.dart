import 'dart:io';

import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/main_db_loader.dart';
import 'package:bahasa/core/utils/random_char.dart';
import 'package:bahasa/features/decks/data/datasources/save_deck.dart';
import 'package:bahasa/features/decks/generate_deck/data/datasources/generate_deck_chunks.dart';
import 'package:bahasa/features/decks/generate_deck/data/datasources/generation_draft_store.dart';
import 'package:bahasa/features/decks/generate_deck/data/datasources/local_gemma_deck_generator_datasource.dart';
import 'package:bahasa/features/decks/generate_deck/domain/entities/deck_generation_draft.dart';
import 'package:bahasa/features/decks/import_deck/data/models/euy_card_model.dart';
import 'package:bahasa/features/decks/import_deck/data/models/euy_deck_model.dart';
import 'package:bahasa/features/login/data/services/model_download_service.dart';
import 'package:bahasa/features/login/domain/entities/ai_model_preference.dart';
import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';
import 'package:bahasa/features/settings/domain/repositories/settings_repository.dart';
import 'package:bahasa/features/settings/settings_dependencies.dart';

import '../../domain/entities/deck_generation_request.dart';
import '../../domain/entities/generated_deck_result.dart';
import '../../domain/repositories/generate_deck_repository.dart';
import '../datasources/ai_deck_json_parser.dart';

/// Generates BYOK decks from durable chunk drafts and keeps local Gemma intact.
class GenerateDeckRepositoryImpl implements GenerateDeckRepository {
  final MainDbLoader _mainDbLoader;
  final DeckDbLoader _deckDbLoader;
  final SettingsRepository _settingsRepository;
  final OnlineAiRepository _onlineAi;
  final LocalGemmaDeckGeneratorDataSource _localGemmaDataSource;
  final ModelDownloadService _downloadService;
  final Directory? _overrideStorageDirectory;
  final GenerationDraftStore _draftStore;

  GenerateDeckRepositoryImpl({
    MainDbLoader? mainDbLoader,
    DeckDbLoader? deckDbLoader,
    SettingsRepository? settingsRepository,
    OnlineAiRepository? onlineAi,
    LocalGemmaDeckGeneratorDataSource? localGemmaDataSource,
    ModelDownloadService? downloadService,
    GenerationDraftStore? draftStore,
    Directory? overrideStorageDirectory,
  }) : _mainDbLoader = mainDbLoader ?? const MainDbLoader(),
       _deckDbLoader = deckDbLoader ?? const DeckDbLoader(),
       _settingsRepository =
           settingsRepository ??
           SettingsDependencies.createSettingsRepository(),
       _onlineAi = onlineAi ?? SettingsDependencies.onlineAi,
       _localGemmaDataSource =
           localGemmaDataSource ?? const LocalGemmaDeckGeneratorDataSource(),
       _downloadService = downloadService ?? ModelDownloadService(),
       _overrideStorageDirectory = overrideStorageDirectory,
       _draftStore =
           draftStore ??
           GenerationDraftStore(directory: overrideStorageDirectory);

  @override
  Future<GeneratedDeckResult> generateDeck(
    DeckGenerationRequest request, {
    void Function(int collected, int total)? onProgress,
    void Function(String modelId)? onModelAttempt,
  }) async {
    try {
      if (!request.isValid) {
        return GeneratedDeckResult.failure('Invalid deck request.');
      }
      final aiMode = await _settingsRepository.getAiModelPreference();
      if (aiMode == AiModelType.disabled) {
        return GeneratedDeckResult.failure(
          'Select an AI model in Settings first.',
        );
      }
      if (aiMode == AiModelType.local) {
        if (request.reviewed != null) throw AiFailure.setup;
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
        return await _save(deck, request.targetCards);
      }

      await _onlineAi.initialize();
      final reviewed = request.reviewed;
      if (reviewed == null ||
          _onlineAi.active?.id != reviewed.id ||
          _onlineAi.active?.model.id != reviewed.model.id) {
        throw AiFailure.setup;
      }
      final existing = await getDraft();
      if (existing != null) {
        return _failure(
          AiFailure.busy,
          'A generation draft is already saved.',
          existing,
        );
      }
      final draft = DeckGenerationDraft(
        id: 'gen_${DateTime.now().millisecondsSinceEpoch}_${randomChar(8)}',
        request: request.withReviewed(null),
        cards: const [],
      );
      await _draftStore.write(draft);
      return await _generateOnline(
        draft,
        reviewed,
        onProgress: onProgress,
        onModelAttempt: onModelAttempt,
      );
    } on AiFailure catch (issue) {
      return GeneratedDeckResult.failure(
        issue == AiFailure.incompleteDeck
            ? 'Not enough unique cards. Deck not saved.'
            : 'AI request stopped.',
        issue,
      );
    } on FormatException {
      return GeneratedDeckResult.failure('Invalid deck output.');
    } catch (_) {
      return GeneratedDeckResult.failure(
        'Could not generate the deck. Please try again.',
      );
    }
  }

  @override
  Future<DeckGenerationDraft?> getDraft() async {
    final draft = await _draftStore.read();
    if (draft == null) return null;
    final saved = await _findSavedDeck(draft.id);
    if (saved != null) {
      await _deleteDraftQuietly();
      return null;
    }
    return draft;
  }

  @override
  Future<GeneratedDeckResult> resumeDraft(
    String draftId,
    AiConnection reviewed, {
    void Function(int collected, int total)? onProgress,
    void Function(String modelId)? onModelAttempt,
  }) async {
    try {
      await _onlineAi.initialize();
      final alreadySaved = await _findSavedDeck(draftId);
      if (alreadySaved != null) {
        await _deleteDraftQuietly();
        return alreadySaved;
      }
      final draft = await _draftStore.read();
      if (draft == null || draft.id != draftId) throw AiFailure.setup;
      if (reviewed.id != _onlineAi.active?.id ||
          reviewed.model.id != _onlineAi.active?.model.id) {
        throw AiFailure.setup;
      }
      return await _generateOnline(
        draft.copyWith(requestPending: false, clearPendingModel: true),
        reviewed,
        onProgress: onProgress,
        onModelAttempt: onModelAttempt,
      );
    } on AiFailure catch (issue) {
      final draft = await _safeReadDraft(draftId);
      return _failure(issue, 'AI request stopped.', draft);
    } catch (_) {
      final draft = await _safeReadDraft(draftId);
      return _failure(AiFailure.uncertain, 'AI request stopped.', draft);
    }
  }

  @override
  Future<GeneratedDeckResult> savePartial(String draftId) async {
    try {
      final alreadySaved = await _findSavedDeck(draftId);
      if (alreadySaved != null) {
        await _deleteDraftQuietly();
        return alreadySaved;
      }
      final draft = await _draftStore.read();
      if (draft == null || draft.id != draftId || draft.cards.isEmpty) {
        throw AiFailure.incompleteDeck;
      }
      final deck = _toDeck(draft);
      await _save(deck, draft.request.targetCards, allowPartial: true);
      await _deleteDraftQuietly();
      return GeneratedDeckResult(
        deckId: deck.id,
        name: deck.name,
        cardCount: deck.listCards.length,
      );
    } on AiFailure catch (issue) {
      return GeneratedDeckResult.failure(
        'Could not save the partial deck.',
        issue,
      );
    } catch (_) {
      return GeneratedDeckResult.failure('Could not save the partial deck.');
    }
  }

  @override
  Future<void> discardDraft(String draftId) async {
    final draft = await _draftStore.read();
    if (draft?.id == draftId) await _draftStore.delete();
  }

  Future<GeneratedDeckResult> _generateOnline(
    DeckGenerationDraft startingDraft,
    AiConnection reviewed, {
    void Function(int collected, int total)? onProgress,
    void Function(String modelId)? onModelAttempt,
  }) async {
    var draft = startingDraft;
    try {
      try {
        await _draftStore.write(draft);
      } catch (_) {
        throw AiFailure.storage;
      }
      return await _onlineAi.run(reviewed, (executeChunk, checkActive) async {
        final request = draft.request.withReviewed(reviewed);
        final deck = await generateDeckChunks(
          request: request,
          executeChunk: executeChunk,
          autoFallback: _onlineAi.autoFallbackEnabled,
          initialCards: draft.cards.map(_toCard).toList(),
          initialName: draft.generatedName,
          initialExplanation: draft.generatedExplanation,
          deckId: draft.id,
          onAttempt: (modelId) async {
            final next = draft.copyWith(
              requestPending: true,
              requestUncertain: false,
              pendingModelId: modelId,
            );
            try {
              await _draftStore.write(next);
              draft = next;
            } catch (_) {
              throw AiFailure.storage;
            }
            onModelAttempt?.call(modelId);
          },
          onChunkCommitted: (cards, name, explanation) async {
            final next = draft.copyWith(
              cards: cards.map(_fromCard).toList(growable: false),
              generatedName: name,
              generatedExplanation: explanation,
              requestPending: false,
              requestUncertain: false,
              clearPendingModel: true,
            );
            try {
              await _draftStore.write(next);
              draft = next;
            } catch (_) {
              throw AiFailure.storage;
            }
          },
          onProgress: onProgress,
        );
        checkActive();
        await _save(deck, draft.request.targetCards, check: checkActive);
        await _deleteDraftQuietly();
        return GeneratedDeckResult(
          deckId: deck.id,
          name: deck.name,
          cardCount: deck.listCards.length,
        );
      });
    } on AiFailure catch (issue) {
      final uncertain = const {
        AiFailure.timeout,
        AiFailure.service,
        AiFailure.invalidOutput,
      }.contains(issue);
      draft = draft.copyWith(
        requestPending: false,
        requestUncertain: uncertain || draft.requestUncertain,
      );
      await _tryWriteDraft(draft);
      return _failure(issue, _failureText(issue), draft);
    } on FormatException {
      draft = draft.copyWith(requestPending: false, requestUncertain: true);
      await _tryWriteDraft(draft);
      return _failure(AiFailure.invalidOutput, 'Invalid deck output.', draft);
    } catch (_) {
      draft = draft.copyWith(requestPending: false, requestUncertain: true);
      await _tryWriteDraft(draft);
      return _failure(AiFailure.uncertain, 'AI request stopped.', draft);
    }
  }

  Future<void> _tryWriteDraft(DeckGenerationDraft draft) async {
    try {
      await _draftStore.write(draft);
    } catch (_) {
      // Keep the original generation error and do not expose storage details.
    }
  }

  Future<void> _deleteDraftQuietly() async {
    try {
      await _draftStore.delete();
    } catch (_) {
      // A saved deck is idempotently detected by its draft ID on next launch.
    }
  }

  Future<DeckGenerationDraft?> _safeReadDraft(String draftId) async {
    try {
      final draft = await _draftStore.read();
      return draft?.id == draftId ? draft : null;
    } catch (_) {
      return null;
    }
  }

  GeneratedDeckResult _failure(
    AiFailure issue,
    String message,
    DeckGenerationDraft? draft,
  ) => GeneratedDeckResult.failure(
    message,
    issue,
    draft?.id,
    draft?.cards.length ?? 0,
    draft?.request.targetCards ?? 0,
    draft?.requestPending ?? false,
    draft?.requestUncertain ?? false,
  );

  String _failureText(AiFailure issue) => switch (issue) {
    AiFailure.incompleteDeck => 'Not enough unique cards. Draft saved.',
    AiFailure.rateLimited => 'The model is rate limited. Draft saved.',
    AiFailure.invalidKey => 'The API key was rejected. Draft saved.',
    AiFailure.offline => 'Connection unavailable. Draft saved.',
    _ => 'AI request stopped. Draft saved.',
  };

  Future<GeneratedDeckResult?> _findSavedDeck(String id) async {
    final db = await _mainDbLoader.openDatabase(
      overrideDirectory: _overrideStorageDirectory,
    );
    try {
      final rows = db.select(
        'SELECT id, name FROM decks WHERE id = ? LIMIT 1;',
        [id],
      );
      if (rows.isEmpty) return null;
      final deckDb = await _deckDbLoader.openDeckDatabase(
        id,
        overrideDirectory: _overrideStorageDirectory,
      );
      try {
        final count =
            deckDb
                    .select('SELECT COUNT(*) AS count FROM cards;')
                    .single['count']
                as int;
        return GeneratedDeckResult(
          deckId: id,
          name: rows.single['name'] as String,
          cardCount: count,
        );
      } finally {
        deckDb.close();
      }
    } finally {
      db.close();
    }
  }

  EuyCardModel _toCard(DeckGenerationDraftCard card) => EuyCardModel(
    idCard: card.id,
    defaultLanguage: card.source,
    translation: card.translation,
    phoneticLang: card.phonetic,
    additionalContext: card.context,
    reps: 0,
    correctAnswer: 0,
    finalScore: 0,
  );

  DeckGenerationDraftCard _fromCard(EuyCardModel card) =>
      DeckGenerationDraftCard(
        id: card.idCard,
        source: card.defaultLanguage,
        translation: card.translation,
        phonetic: card.phoneticLang,
        context: card.additionalContext,
      );

  EuyDeckModel _toDeck(DeckGenerationDraft draft) =>
      AiDeckJsonParser.buildEuyDeck(
        request: draft.request,
        generatedName: draft.generatedName,
        generatedExplanation: draft.generatedExplanation,
        cards: draft.cards.map(_toCard).toList(),
        deckId: draft.id,
      );

  Future<GeneratedDeckResult> _save(
    EuyDeckModel deck,
    int targetCards, {
    void Function()? check,
    bool allowPartial = false,
  }) async {
    if (deck.listCards.isEmpty ||
        (!allowPartial && deck.listCards.length != targetCards) ||
        deck.listCards.length > targetCards) {
      throw AiFailure.incompleteDeck;
    }
    await saveDeck(
      deck,
      mainLoader: _mainDbLoader,
      deckLoader: _deckDbLoader,
      directory: _overrideStorageDirectory,
      beforeWrite: check,
    );
    return GeneratedDeckResult(
      deckId: deck.id,
      name: deck.name,
      cardCount: deck.listCards.length,
    );
  }
}
