import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';

/// Represents the outcome of the deck generation operation.
class GeneratedDeckResult {
  /// Unique identifier of the created deck.
  final String deckId;

  /// Deck title.
  final String name;

  /// Total count of cards generated.
  final int cardCount;

  /// Whether creation succeeded.
  final bool isSuccess;

  /// Error message if generation failed.
  final String? errorMessage;

  final AiFailure? issue;
  final String? draftId;
  final int readyCardCount;
  final int targetCards;
  final bool requestPending;
  final bool requestUncertain;

  const GeneratedDeckResult({
    this.issue,
    required this.deckId,
    required this.name,
    required this.cardCount,
    this.isSuccess = true,
    this.errorMessage,
    this.draftId,
    this.readyCardCount = 0,
    this.targetCards = 0,
    this.requestPending = false,
    this.requestUncertain = false,
  });

  factory GeneratedDeckResult.failure(
    String message, [
    AiFailure? issue,
    String? draftId,
    int readyCardCount = 0,
    int targetCards = 0,
    bool requestPending = false,
    bool requestUncertain = false,
  ]) {
    return GeneratedDeckResult(
      deckId: '',
      name: '',
      cardCount: 0,
      isSuccess: false,
      errorMessage: message,
      issue: issue,
      draftId: draftId,
      readyCardCount: readyCardCount,
      targetCards: targetCards,
      requestPending: requestPending,
      requestUncertain: requestUncertain,
    );
  }
}
