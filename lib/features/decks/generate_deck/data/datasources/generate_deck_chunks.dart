import 'dart:math' as math;

import 'package:bahasa/features/decks/generate_deck/domain/entities/deck_generation_request.dart';
import 'package:bahasa/features/decks/import_deck/data/models/euy_card_model.dart';
import 'package:bahasa/features/decks/import_deck/data/models/euy_deck_model.dart';
import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';

import 'ai_deck_json_parser.dart';

class _ChunkContent {
  const _ChunkContent(this.cards, this.name, this.explanation);
  final List<EuyCardModel> cards;
  final String? name;
  final String? explanation;
}

_ChunkContent _decodeChunk(String raw) {
  final json = AiDeckJsonParser.cleanAndDecodeJson(raw);
  final rows = json['cards'];
  if (rows is! List) throw const FormatException('Missing cards.');
  final cards = AiDeckJsonParser.parseCards(rows);
  if (cards.isEmpty) throw const FormatException('No valid cards.');
  return _ChunkContent(
    cards,
    json['name']?.toString(),
    json['explanationRolePlay']?.toString(),
  );
}

/// Generates only missing cards, commits every valid chunk, and returns a deck
/// once the exact target count has been reached.
Future<EuyDeckModel> generateDeckChunks({
  required DeckGenerationRequest request,
  Future<String?> Function(String prompt)? generate,
  AiChunkExecutor? executeChunk,
  bool autoFallback = false,
  List<EuyCardModel> initialCards = const [],
  String? initialName,
  String? initialExplanation,
  Future<void> Function(List<EuyCardModel>, String?, String?)? onChunkCommitted,
  Future<void> Function(String modelId)? onAttempt,
  void Function(int collected, int total)? onProgress,
  String? deckId,
}) async {
  final total = request.targetCards;
  if (!request.isValid || (generate == null && executeChunk == null)) {
    throw const FormatException('Invalid deck request.');
  }
  if (initialCards.length > total) {
    throw const FormatException('Draft has too many cards.');
  }

  final cards = List<EuyCardModel>.of(initialCards);
  final seen = <String>{};
  final spaces = RegExp(r'\s+');
  for (final card in cards) {
    final normalized = card.defaultLanguage
        .toLowerCase()
        .replaceAll(spaces, ' ')
        .trim();
    if (normalized.isEmpty || !seen.add(normalized)) {
      throw const FormatException('Draft contains duplicate cards.');
    }
  }
  String? name = initialName;
  String? explanation = initialExplanation;
  onProgress?.call(cards.length, total);

  final remaining = total - cards.length;
  final planned = remaining == 0
      ? 0
      : (remaining + request.cardsPerChunk - 1) ~/ request.cardsPerChunk;
  final maxRequests = request.reviewed == null
      ? planned + 2
      : math.min(remaining, planned + 2);

  for (var call = 0; call < maxRequests && cards.length < total; call++) {
    final prompt = _buildChunkPrompt(
      request: request,
      startNum: cards.length + 1,
      endNum:
          cards.length + math.min(request.cardsPerChunk, total - cards.length),
      existingCards: cards,
    );
    final before = cards.length;
    try {
      final _ChunkContent content;
      if (executeChunk case final executor?) {
        content = await executor<_ChunkContent>(
          prompt,
          _decodeChunk,
          autoFallback: autoFallback,
          onAttempt: (modelId) async => onAttempt?.call(modelId),
        );
      } else {
        final raw = await generate!(prompt);
        content = _decodeChunk(raw ?? '');
      }
      if (cards.isEmpty) {
        name = content.name;
        explanation = content.explanation;
      }
      for (final item in content.cards) {
        final word = item.defaultLanguage
            .toLowerCase()
            .replaceAll(spaces, ' ')
            .trim();
        if (seen.add(word)) cards.add(item);
        if (cards.length == total) break;
      }
      await onChunkCommitted?.call(cards, name, explanation);
    } on FormatException {
      // Local Gemma can continue after malformed output. BYOK decoding occurs
      // inside executeChunk so it can apply the selected fallback policy.
      if (request.reviewed != null || executeChunk != null) rethrow;
    }
    if (cards.length > before) onProgress?.call(cards.length, total);
    if (total - cards.length >
        (maxRequests - call - 1) * request.cardsPerChunk) {
      break;
    }
  }
  if (cards.length != total) throw AiFailure.incompleteDeck;
  return AiDeckJsonParser.buildEuyDeck(
    request: request,
    generatedName: name,
    generatedExplanation: explanation,
    cards: cards,
    deckId: deckId,
  );
}

String _buildChunkPrompt({
  required DeckGenerationRequest request,
  required int startNum,
  required int endNum,
  required List<EuyCardModel> existingCards,
}) {
  final existingWords = existingCards.map((c) => c.defaultLanguage).join(', ');
  final excludeNotice = existingWords.isNotEmpty
      ? 'Dilarang keras menggunakan kata-kata yang sudah ada ini: [$existingWords].'
      : '';

  return '''
Buatkan kartu kosakata bahasa asing dalam format JSON valid satu baris (minified JSON) tanpa tambahan teks pengantar, tanpa penjelasan penutup, dan tanpa blok kode markdown (```json), dengan struktur objek utama yang wajib dipatuhi secara persis: {"name": string, "explanationRolePlay": string, "cards": [{"defaultLanguage": string, "translation": string, "phoneticLang": string, "additionalContext": string}]}.

Parameter dek yang diminta:
- Judul / Topik: "${request.name}"
- Bahasa Target (Kode/Nama): "${request.language}"
- Tingkat Kesulitan: "${request.difficulty}"
- Deskripsi / Fokus Khusus: "${request.description}"

Aturan pembuatan bagian ini (nomor $startNum sampai $endNum dari ${request.targetCards}):
(1) Properti "name" wajib diisi dengan judul dek dalam bahasa Inggris beserta tingkat kesulitannya, dan properti "explanationRolePlay" diisi dengan penjelasan singkat dalam bahasa Indonesia mengenai topik serta tingkat kesulitan yang diminta.
(2) Di dalam array "cards", WAJIB memuat tepat ${endNum - startNum + 1} kosakata atau frasa unik untuk bagian ini (nomor $startNum sampai $endNum), tanpa duplikasi kata, pengulangan elemen, ataupun kesamaan konsep sama sekali. $excludeNotice
(3) Setiap objek di dalam "defaultLanguage" berisi kata atau frasa dalam bahasa Indonesia.
(4) Properti "translation" berisi terjemahan kosakata ke bahasa target menggunakan aksara aslinya.
(5) Properti "phoneticLang" memuat transkripsi fonetik atau panduan cara baca.
(6) Properti "additionalContext" menggunakan bahasa Indonesia dengan pola "Kelas Kata | Kategori Topik: Penjelasan".
''';
}
