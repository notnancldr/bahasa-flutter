import 'dart:math' as math;

import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';

/// Parameter model containing configuration options collected during the wizard flow.
class DeckGenerationRequest {
  /// User-defined title for the deck.
  final String name;

  /// Target country/language code.
  final String language;

  /// Selected proficiency level: `beginner`, `intermediate`, or `expert`.
  final String difficulty;

  /// Study focus or description prompt for card generation.
  final String description;

  final int targetCards;
  final AiConnection? reviewed;

  const DeckGenerationRequest({
    this.reviewed,
    required this.name,
    required this.language,
    required this.difficulty,
    required this.description,
    required this.targetCards,
  });

  int get cardsPerChunk => reviewed?.model.cardsPerChunk ?? 10;

  // Allow two shortfalls. The review screen and generator share this budget.
  int get maxRequests {
    final planned = 1 + (targetCards - 1) ~/ cardsPerChunk;
    return reviewed == null ? planned + 2 : math.min(targetCards, planned + 2);
  }

  bool get isValid =>
      targetCards > 0 &&
      name.trim().isNotEmpty &&
      language.trim().isNotEmpty &&
      difficulty.trim().isNotEmpty;

  DeckGenerationRequest withReviewed(AiConnection? connection) =>
      DeckGenerationRequest(
        name: name,
        language: language,
        difficulty: difficulty,
        description: description,
        targetCards: targetCards,
        reviewed: connection,
      );
}
