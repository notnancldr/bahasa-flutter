import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';

import '../entities/deck_generation_draft.dart';
import '../entities/deck_generation_request.dart';
import '../entities/generated_deck_result.dart';

/// Repository interface handling AI deck generation and persistence.
abstract class GenerateDeckRepository {
  /// Generates cards based on [request] and records them into local SQLite databases.
  Future<GeneratedDeckResult> generateDeck(
    DeckGenerationRequest request, {
    void Function(int collected, int total)? onProgress,
    void Function(String modelId)? onModelAttempt,
  });

  Future<DeckGenerationDraft?> getDraft();

  Future<GeneratedDeckResult> resumeDraft(
    String draftId,
    AiConnection reviewed, {
    void Function(int collected, int total)? onProgress,
    void Function(String modelId)? onModelAttempt,
  });

  Future<GeneratedDeckResult> savePartial(String draftId);

  Future<void> discardDraft(String draftId);
}
