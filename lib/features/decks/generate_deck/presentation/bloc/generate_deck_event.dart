import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';
import 'package:flutter/foundation.dart';

@immutable
sealed class GenerateDeckEvent {
  const GenerateDeckEvent();
}

class DeckNameChanged extends GenerateDeckEvent {
  final String name;
  const DeckNameChanged(this.name);
}

class DeckCountryChanged extends GenerateDeckEvent {
  final String languageCode;
  const DeckCountryChanged(this.languageCode);
}

class DeckDifficultyChanged extends GenerateDeckEvent {
  final String difficulty;
  const DeckDifficultyChanged(this.difficulty);
}

class DeckDescriptionChanged extends GenerateDeckEvent {
  final String description;
  const DeckDescriptionChanged(this.description);
}

class NextStepRequested extends GenerateDeckEvent {
  const NextStepRequested();
}

class PreviousStepRequested extends GenerateDeckEvent {
  const PreviousStepRequested();
}

class JumpToStepRequested extends GenerateDeckEvent {
  final int stepIndex;
  const JumpToStepRequested(this.stepIndex);
}

class SubmitGenerationRequested extends GenerateDeckEvent {
  final AiConnection? reviewed;
  final int targetCards;
  const SubmitGenerationRequested({required this.targetCards, this.reviewed});
}

class ConfirmGenerationCompleted extends GenerateDeckEvent {
  const ConfirmGenerationCompleted();
}

class RestoreGenerationDraftRequested extends GenerateDeckEvent {
  const RestoreGenerationDraftRequested();
}

class ResumeGenerationRequested extends GenerateDeckEvent {
  const ResumeGenerationRequested({
    required this.draftId,
    required this.reviewed,
  });

  final String draftId;
  final AiConnection reviewed;
}

class SavePartialGenerationRequested extends GenerateDeckEvent {
  const SavePartialGenerationRequested(this.draftId);
  final String draftId;
}

class DiscardGenerationDraftRequested extends GenerateDeckEvent {
  const DiscardGenerationDraftRequested(this.draftId);
  final String draftId;
}
