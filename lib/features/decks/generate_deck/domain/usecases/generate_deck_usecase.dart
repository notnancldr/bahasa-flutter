import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';

import '../entities/deck_generation_draft.dart';
import '../entities/deck_generation_request.dart';
import '../entities/generated_deck_result.dart';
import '../repositories/generate_deck_repository.dart';

/// Use case that orchestrates deck generation.
class GenerateDeckUseCase {
  final GenerateDeckRepository _repository;

  const GenerateDeckUseCase(this._repository);

  Future<GeneratedDeckResult> call(
    DeckGenerationRequest request, {
    void Function(int collected, int total)? onProgress,
    void Function(String modelId)? onModelAttempt,
  }) => _repository.generateDeck(
    request,
    onProgress: onProgress,
    onModelAttempt: onModelAttempt,
  );

  Future<DeckGenerationDraft?> getDraft() => _repository.getDraft();

  Future<GeneratedDeckResult> resumeDraft(
    String draftId,
    AiConnection reviewed, {
    void Function(int collected, int total)? onProgress,
    void Function(String modelId)? onModelAttempt,
  }) => _repository.resumeDraft(
    draftId,
    reviewed,
    onProgress: onProgress,
    onModelAttempt: onModelAttempt,
  );

  Future<GeneratedDeckResult> savePartial(String draftId) =>
      _repository.savePartial(draftId);

  Future<void> discardDraft(String draftId) =>
      _repository.discardDraft(draftId);
}
