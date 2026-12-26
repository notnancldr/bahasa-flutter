import 'package:bahasa/features/decks/generate_deck/domain/entities/deck_generation_request.dart';
import 'package:bahasa/features/decks/import_deck/data/models/euy_card_model.dart';
import 'package:bahasa/features/decks/import_deck/data/models/euy_deck_model.dart';

import 'ai_deck_json_parser.dart';

/// For metered requests, stop at the first failure and report any partial deck.
Future<EuyDeckModel> generateDeckChunks({
  required DeckGenerationRequest request,
  required int totalChunks,
  required int cardsPerChunk,
  required Duration retryDelay,
  required Future<String?> Function(String prompt) generate,
  void Function(int collected, int total)? onProgress,
  void Function(Object error)? onPartialFailure,
}) async {
  final total = totalChunks * cardsPerChunk;
  final cards = <EuyCardModel>[];
  String? name;
  String? explanation;
  onProgress?.call(0, total);

  chunks:
  for (var index = 0; index < totalChunks; index++) {
    final prompt = _buildChunkPrompt(
      request: request,
      chunkIndex: index,
      totalChunks: totalChunks,
      startNum: index * cardsPerChunk + 1,
      endNum: (index + 1) * cardsPerChunk,
      existingCards: cards,
    );
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        final text = await generate(prompt);
        final json = AiDeckJsonParser.cleanAndDecodeJson(text ?? '');
        final rows = json['cards'];
        if (rows is! List) throw const FormatException('Missing cards.');
        final items = AiDeckJsonParser.parseCards(rows);
        if (items.isEmpty) throw const FormatException('No valid cards.');
        if (index == 0) {
          name = json['name']?.toString();
          explanation = json['explanationRolePlay']?.toString();
        }
        cards.addAll(items.take(cardsPerChunk));
      } catch (error) {
        if (onPartialFailure != null) {
          if (cards.isEmpty) rethrow;
          onPartialFailure(error);
          break chunks;
        }
        if (attempt == 3) {
          if (cards.isEmpty) rethrow;
          break;
        }
        await Future<void>.delayed(retryDelay);
        continue;
      }
      onProgress?.call(cards.length, total);
      break;
    }
  }
  return AiDeckJsonParser.buildEuyDeck(
    request: request,
    generatedName: name,
    generatedExplanation: explanation,
    cards: cards,
  );
}

String _buildChunkPrompt({
  required DeckGenerationRequest request,
  required int chunkIndex,
  required int totalChunks,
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

Aturan pembuatan bagian ini (Bagian ${chunkIndex + 1} dari $totalChunks, nomor $startNum sampai $endNum):
(1) Properti "name" wajib diisi dengan judul dek dalam bahasa Inggris beserta tingkat kesulitannya, dan properti "explanationRolePlay" diisi dengan penjelasan singkat dalam bahasa Indonesia mengenai topik serta tingkat kesulitan yang diminta.
(2) Di dalam array "cards", WAJIB memuat tepat ${endNum - startNum + 1} kosakata atau frasa unik untuk bagian ini (nomor $startNum sampai $endNum), tanpa duplikasi kata, pengulangan elemen, ataupun kesamaan konsep sama sekali. $excludeNotice
(3) Setiap objek di dalam array "cards" wajib memiliki properti "defaultLanguage" berisi kata atau frasa dalam bahasa Indonesia.
(4) Properti "translation" wajib berisi terjemahan kosakata ke bahasa target menggunakan aksara aslinya secara murni tanpa romanisasi, tanpa tanda kurung, dan tanpa teks tambahan.
(5) Properti "phoneticLang" wajib memuat transkripsi fonetik atau panduan cara baca dari kosakata bahasa target tersebut.
(6) Properti "additionalContext" wajib menggunakan bahasa Indonesia dengan pola format "Kelas Kata | Kategori Topik: Penjelasan" yang secara ketat mendefinisikan arti kosakata berdasarkan makna kontekstual dan fungsi penggunaannya yang sebenarnya di dunia nyata, bukan terjemahan harfiah atau literal.
''';
}
