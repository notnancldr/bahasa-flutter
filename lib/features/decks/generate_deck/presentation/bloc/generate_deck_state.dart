import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/deck_generation_request.dart';
import '../../domain/entities/deck_generation_draft.dart';
import '../../domain/entities/generated_deck_result.dart';

@immutable
sealed class GenerateDeckState {
  const GenerateDeckState();
}

/// Wizard step state collecting user configuration.
class GenerateDeckWizardState extends GenerateDeckState {
  /// Current step index:
  /// 0 = Name, 1 = Country, 2 = Difficulty, 3 = Description, 4 = Review
  final int step;

  final String name;
  final String language;
  final String difficulty;
  final String description;

  const GenerateDeckWizardState({
    this.step = 0,
    this.name = '',
    this.language = '',
    this.difficulty = 'intermediate',
    this.description = '',
  });

  bool get isNameValid => name.trim().isNotEmpty;
  bool get isLanguageValid => language.trim().isNotEmpty;
  bool get isDifficultyValid => difficulty.trim().isNotEmpty;

  bool get canProceedToNext {
    return switch (step) {
      0 => isNameValid,
      1 => isLanguageValid,
      2 => isDifficultyValid,
      3 => true,
      _ => true,
    };
  }

  DeckGenerationRequest toRequest(int targetCards, [AiConnection? reviewed]) {
    return DeckGenerationRequest(
      reviewed: reviewed,
      targetCards: targetCards,
      name: name,
      language: language,
      difficulty: difficulty,
      description: description,
    );
  }

  GenerateDeckWizardState copyWith({
    int? step,
    String? name,
    String? language,
    String? difficulty,
    String? description,
  }) {
    return GenerateDeckWizardState(
      step: step ?? this.step,
      name: name ?? this.name,
      language: language ?? this.language,
      difficulty: difficulty ?? this.difficulty,
      description: description ?? this.description,
    );
  }
}

/// In-progress state while AI generation is executing.
class GenerateDeckInProgressState extends GenerateDeckState {
  final String deckName;
  final String language;
  final int collectedCards;
  final int totalCards;
  final bool isLocalAi;
  final String? activeModel;
  final int jobId, commit;

  const GenerateDeckInProgressState({
    required this.deckName,
    required this.language,
    this.collectedCards = 0,
    required this.totalCards,
    this.isLocalAi = false,
    this.activeModel,
    this.jobId = 0,
    this.commit = 0,
  });

  GenerateDeckInProgressState copyWith({
    String? activeModel,
    int? commit,
    int? collectedCards,
    int? totalCards,
  }) {
    return GenerateDeckInProgressState(
      deckName: deckName,
      language: language,
      collectedCards: collectedCards ?? this.collectedCards,
      totalCards: totalCards ?? this.totalCards,
      isLocalAi: isLocalAi,
      activeModel: activeModel ?? this.activeModel,
      jobId: jobId,
      commit: commit ?? this.commit,
    );
  }
}

/// Error state when generation fails.
class GenerateDeckErrorState extends GenerateDeckState {
  final String errorMessage;

  final AiFailure? issue;
  final String? draftId;
  final String? failedConnectionId;
  final int readyCardCount;
  final int targetCards;
  final bool requestPending;
  final bool requestUncertain;

  const GenerateDeckErrorState(
    this.errorMessage, {
    this.issue,
    this.draftId,
    this.failedConnectionId,
    this.readyCardCount = 0,
    this.targetCards = 0,
    this.requestPending = false,
    this.requestUncertain = false,
  });
}

/// Restored local progress. Showing this state never starts a network request.
class GenerateDeckDraftAvailableState extends GenerateDeckState {
  const GenerateDeckDraftAvailableState(this.draft);
  final DeckGenerationDraft draft;
}

/// Success state after generation finishes.
class GenerateDeckSuccessState extends GenerateDeckState {
  final GeneratedDeckResult result;

  const GenerateDeckSuccessState(this.result);
}
