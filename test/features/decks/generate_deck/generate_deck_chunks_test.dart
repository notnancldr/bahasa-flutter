import 'package:bahasa/features/decks/generate_deck/data/datasources/generate_deck_chunks.dart';
import 'package:bahasa/features/decks/generate_deck/domain/entities/deck_generation_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const request = DeckGenerationRequest(
    name: 'Animals',
    language: 'en',
    difficulty: 'beginner',
    description: '',
  );

  test(
    'retries bad JSON, caps a chunk and keeps earlier cards on failure',
    () async {
      var calls = 0;
      final progress = <int>[];
      final result = await generateDeckChunks(
        request: request,
        totalChunks: 2,
        cardsPerChunk: 1,
        retryDelay: Duration.zero,
        generate: (prompt) async {
          calls++;
          if (calls != 2) return 'bad JSON';
          return '{"cards":[{"defaultLanguage":"Kucing","translation":"Cat"},'
              '{"defaultLanguage":"Anjing","translation":"Dog"}]}';
        },
        onProgress: (count, total) {
          expect(total, 2);
          progress.add(count);
        },
      );
      expect(result.listCards.single.translation, 'Cat');
      expect(calls, 5);
      expect(progress, [0, 1]);
    },
  );
}
