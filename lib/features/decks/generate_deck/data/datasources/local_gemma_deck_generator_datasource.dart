import 'package:bahasa/features/decks/generate_deck/domain/entities/deck_generation_request.dart';
import 'package:bahasa/features/decks/import_deck/data/models/euy_deck_model.dart';
import 'package:flutter_litert_lm/flutter_litert_lm.dart';

import 'generate_deck_chunks.dart';

/// Data source executing on-device AI deck generation via Gemma 4 E2B LiteRT-LM.
class LocalGemmaDeckGeneratorDataSource {
  const LocalGemmaDeckGeneratorDataSource();

  Future<EuyDeckModel> generateDeck({
    required DeckGenerationRequest request,
    required String modelPath,
    void Function(int collected, int total)? onProgress,
  }) async {
    final engine = await LiteLmEngine.create(
      LiteLmEngineConfig(modelPath: modelPath, backend: LiteLmBackend.cpu),
    );

    try {
      return await generateDeckChunks(
        request: request,
        onProgress: onProgress,
        generate: (prompt) async {
          final conversation = await engine.createConversation();
          try {
            return (await conversation.sendMessage(prompt)).text;
          } finally {
            await conversation.dispose();
          }
        },
      );
    } finally {
      await engine.dispose();
    }
  }
}
