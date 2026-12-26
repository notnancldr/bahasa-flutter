import 'package:bahasa/features/decks/generate_deck/domain/entities/deck_generation_request.dart';
import 'package:bahasa/features/decks/import_deck/data/models/euy_deck_model.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import 'generate_deck_chunks.dart';

/// Data source executing online AI deck generation via Google Gemini API
/// with chunking progress updates and background retry resilience.
class GeminiDeckGeneratorDataSource {
  const GeminiDeckGeneratorDataSource();

  /// Generates a deck of 100 vocabulary cards using Gemini API in 4 chunks (25 cards each) with retries.
  Future<EuyDeckModel> generateDeck({
    required DeckGenerationRequest request,
    required String apiKey,
    void Function(int collected, int total)? onProgress,
  }) async {
    final model = GenerativeModel(
      model: 'gemini-3.8-flash',
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        temperature: 0.7,
        maxOutputTokens: 8192,
      ),
    );

    return generateDeckChunks(
      request: request,
      totalChunks: 4,
      cardsPerChunk: 25,
      retryDelay: const Duration(seconds: 1),
      onProgress: onProgress,
      generate: (prompt) async =>
          (await model.generateContent([Content.text(prompt)])).text,
    );
  }
}
