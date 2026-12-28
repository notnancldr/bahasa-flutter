import 'dart:convert';

import 'package:bahasa/features/decks/generate_deck/data/datasources/generate_deck_chunks.dart';
import 'package:bahasa/features/decks/generate_deck/domain/entities/deck_generation_request.dart';
import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';
import 'package:flutter_test/flutter_test.dart';

DeckGenerationRequest _request(int target) => DeckGenerationRequest(
  name: 'Animals',
  language: 'en',
  difficulty: 'beginner',
  description: '',
  targetCards: target,
);

String _answer(List<String> words) => jsonEncode({
  'cards': [
    for (final word in words)
      {'defaultLanguage': word, 'translation': 'Translation of $word'},
  ],
});

void main() {
  test(
    'local generation requests only the remainder and trims excess',
    () async {
      final prompts = <String>[];
      final progress = <int>[];
      final deck = await generateDeckChunks(
        request: _request(13),
        generate: (prompt) async {
          prompts.add(prompt);
          return _answer(List.generate(10, (i) => 'word-${prompts.length}-$i'));
        },
        onProgress: (count, total) {
          expect(total, 13);
          progress.add(count);
        },
      );
      expect(prompts, hasLength(2));
      expect(prompts.first, contains('tepat 10 kosakata'));
      expect(prompts.last, contains('tepat 3 kosakata'));
      expect(progress, [0, 10, 13]);
      expect(deck.listCards, hasLength(13));
    },
  );

  test(
    'local retries bad JSON, skips duplicates and fills the exact gap',
    () async {
      final prompts = <String>[];
      final responses = [
        'bad JSON',
        _answer([' Kucing kecil ', 'kucing  KECIL', '  ', 'Anjing']),
        _answer(['ANJING', 'Sapi', 'Kambing']),
      ];
      final result = await generateDeckChunks(
        request: _request(3),
        generate: (prompt) async {
          prompts.add(prompt);
          return responses.removeAt(0);
        },
      );
      expect(prompts.last, contains('tepat 1 kosakata'));
      expect(prompts.last, contains('Kucing kecil'));
      expect(result.listCards.map((c) => c.defaultLanguage), [
        'Kucing kecil',
        'Anjing',
        'Sapi',
      ]);
    },
  );

  test(
    'repeated identical output stops without returning a partial deck',
    () async {
      var calls = 0;
      await expectLater(
        generateDeckChunks(
          request: _request(2),
          generate: (_) async {
            calls++;
            return _answer(['Kucing']);
          },
        ),
        throwsA(AiFailure.incompleteDeck),
      );
      expect(calls, 3);
    },
  );

  test('invalid targets never reach the model', () async {
    for (final count in [-1, 0]) {
      await expectLater(
        generateDeckChunks(
          request: _request(count),
          generate: (_) async => fail('Unexpected model call'),
        ),
        throwsFormatException,
      );
    }
  });
}
