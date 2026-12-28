import 'deck_generation_request.dart';

/// Local, key-free progress saved between successful generation chunks.
class DeckGenerationDraft {
  const DeckGenerationDraft({
    required this.id,
    required this.request,
    required this.cards,
    this.generatedName,
    this.generatedExplanation,
    this.requestPending = false,
    this.requestUncertain = false,
    this.pendingModelId,
  });

  final String id;
  final DeckGenerationRequest request;
  final List<DeckGenerationDraftCard> cards;
  final String? generatedName;
  final String? generatedExplanation;
  final bool requestPending;
  final bool requestUncertain;
  final String? pendingModelId;

  int get remainingCards =>
      (request.targetCards - cards.length).clamp(0, request.targetCards);

  DeckGenerationDraft copyWith({
    List<DeckGenerationDraftCard>? cards,
    String? generatedName,
    String? generatedExplanation,
    bool? requestPending,
    bool? requestUncertain,
    String? pendingModelId,
    bool clearPendingModel = false,
  }) => DeckGenerationDraft(
    id: id,
    request: request,
    cards: cards ?? this.cards,
    generatedName: generatedName ?? this.generatedName,
    generatedExplanation: generatedExplanation ?? this.generatedExplanation,
    requestPending: requestPending ?? this.requestPending,
    requestUncertain: requestUncertain ?? this.requestUncertain,
    pendingModelId: clearPendingModel
        ? null
        : pendingModelId ?? this.pendingModelId,
  );
}

class DeckGenerationDraftCard {
  const DeckGenerationDraftCard({
    required this.id,
    required this.source,
    required this.translation,
    this.phonetic = '',
    this.context = '',
  });

  final String id;
  final String source;
  final String translation;
  final String phonetic;
  final String context;
}
