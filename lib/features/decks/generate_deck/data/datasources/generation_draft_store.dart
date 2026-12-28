import 'dart:convert';
import 'dart:io';

import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/features/decks/generate_deck/domain/entities/deck_generation_draft.dart';
import 'package:bahasa/features/decks/generate_deck/domain/entities/deck_generation_request.dart';
import 'package:path_provider/path_provider.dart';

/// Atomic local storage for one resumable deck generation. It never receives a
/// connection or API key; only the prompt fields and already generated cards.
class GenerationDraftStore {
  const GenerationDraftStore({this.directory});

  final Directory? directory;
  static const _fileName = 'generation_draft.json';
  static const _maxBytes = 8 * 1024 * 1024;

  Future<File> _file() async {
    final root = directory ?? await getApplicationSupportDirectory();
    return File('${root.path}${Platform.pathSeparator}$_fileName');
  }

  Future<DeckGenerationDraft?> read() async {
    final file = await _file();
    if (!await file.exists()) return null;
    final length = await file.length();
    if (length <= 0 || length > _maxBytes) {
      throw const FormatException('Invalid generation draft size.');
    }
    final raw = jsonDecode(await file.readAsString());
    if (raw is! Map<String, dynamic> || raw['version'] != 1) {
      throw const FormatException('Invalid generation draft.');
    }
    final id = raw['id'];
    final name = raw['name'];
    final language = raw['language'];
    final difficulty = raw['difficulty'];
    final description = raw['description'];
    final target = raw['targetCards'];
    final cardsRaw = raw['cards'];
    if (id is! String ||
        name is! String ||
        language is! String ||
        difficulty is! String ||
        description is! String ||
        target is! int ||
        target <= 0 ||
        cardsRaw is! List ||
        cardsRaw.length > target) {
      throw const FormatException('Invalid generation draft fields.');
    }
    DeckDbLoader.validateId(id);
    final cards = <DeckGenerationDraftCard>[];
    final cardIds = <String>{};
    final words = <String>{};
    for (final row in cardsRaw) {
      if (row is! Map<String, dynamic>) {
        throw const FormatException('Invalid draft card.');
      }
      final cardId = row['id'];
      final source = row['source'];
      final translation = row['translation'];
      final phonetic = row['phonetic'];
      final context = row['context'];
      if (cardId is! String ||
          source is! String ||
          translation is! String ||
          phonetic is! String ||
          context is! String ||
          cardId.isEmpty ||
          source.trim().isEmpty ||
          translation.trim().isEmpty ||
          !cardIds.add(cardId) ||
          !words.add(
            source.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim(),
          )) {
        throw const FormatException('Invalid or duplicate draft card.');
      }
      cards.add(
        DeckGenerationDraftCard(
          id: cardId,
          source: source,
          translation: translation,
          phonetic: phonetic,
          context: context,
        ),
      );
    }
    final pendingModelId = raw['pendingModelId'];
    final generatedName = raw['generatedName'];
    final generatedExplanation = raw['generatedExplanation'];
    if (pendingModelId != null && pendingModelId is! String ||
        generatedName != null && generatedName is! String ||
        generatedExplanation != null && generatedExplanation is! String) {
      throw const FormatException('Invalid generation draft metadata.');
    }
    return DeckGenerationDraft(
      id: id,
      request: DeckGenerationRequest(
        name: name,
        language: language,
        difficulty: difficulty,
        description: description,
        targetCards: target,
      ),
      cards: List.unmodifiable(cards),
      generatedName: generatedName as String?,
      generatedExplanation: generatedExplanation as String?,
      requestPending: raw['requestPending'] == true,
      requestUncertain: raw['requestUncertain'] == true,
      pendingModelId: pendingModelId as String?,
    );
  }

  Future<void> write(DeckGenerationDraft draft) async {
    DeckDbLoader.validateId(draft.id);
    if (draft.cards.length > draft.request.targetCards) {
      throw const FormatException('Too many draft cards.');
    }
    final file = await _file();
    await file.parent.create(recursive: true);
    final temporary = File('${file.path}.tmp');
    final bytes = utf8.encode(
      jsonEncode({
        'version': 1,
        'id': draft.id,
        'name': draft.request.name,
        'language': draft.request.language,
        'difficulty': draft.request.difficulty,
        'description': draft.request.description,
        'targetCards': draft.request.targetCards,
        'generatedName': draft.generatedName,
        'generatedExplanation': draft.generatedExplanation,
        'requestPending': draft.requestPending,
        'requestUncertain': draft.requestUncertain,
        'pendingModelId': draft.pendingModelId,
        'cards': [
          for (final card in draft.cards)
            {
              'id': card.id,
              'source': card.source,
              'translation': card.translation,
              'phonetic': card.phonetic,
              'context': card.context,
            },
        ],
      }),
    );
    if (bytes.length > _maxBytes) {
      throw const FormatException('Generation draft is too large.');
    }
    await temporary.writeAsBytes(bytes, flush: true);
    await temporary.rename(file.path);
  }

  Future<void> delete() async {
    final file = await _file();
    final temporary = File('${file.path}.tmp');
    if (await temporary.exists()) await temporary.delete();
    if (await file.exists()) await file.delete();
  }
}
