import 'dart:convert';
import 'dart:io';

import 'package:bahasa/features/decks/import_deck/data/models/euy_deck_model.dart';
import 'package:bahasa/features/voice/clips.dart';
import 'package:bahasa/features/voice/euy_audio.dart';
import 'package:bahasa/features/voice/voice_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = jsonDecode(File('assets/voices.json').readAsStringSync());
  final models = [for (final row in manifest['models']) VoiceModel(row)];
  test('Only choose compatible locales and opt-in natural speech', () {
    VoiceModel? choose(String code, [VoiceMode mode = VoiceMode.automatic]) =>
        pickVoice(models, code, mode);
    expect(choose('en')?.family, 'kitten');
    expect(choose('en_US', VoiceMode.natural)?.family, 'kokoro');
    expect(choose('en', VoiceMode.device), isNull);
    expect(choose('en-GB'), isNull);
    for (final code in ['de', 'es', 'fr']) {
      expect(choose(code, VoiceMode.natural)?.family, 'piper');
    }
    for (final code in ['ja', 'ko', 'id', 'zz']) {
      expect(choose(code), isNull);
    }
  });

  test('Reject unapproved licenses and non-HTTPS sources', () {
    for (final changes in [
      {'license': 'CC-BY-NC-4.0'},
      {'url': 'http://example.org/a'},
      {'commercial': false},
      {'redistributeAudio': false},
    ]) {
      expect(
        () => VoiceModel({...models.first.json, ...changes}),
        throwsFormatException,
      );
    }
  });

  test('Legacy text survives unsupported or oversized audio', () async {
    final card = <String, dynamic>{
      'idCard': 'c',
      'defaultLanguage': 'halo',
      'translation': 'hello',
      'phoneticLang': '',
      'additionalContext': '',
      'reps': 0,
      'correctAnswer': 0,
      'finalScore': 0,
    };
    final data = <String, dynamic>{
      'id': 'test',
      'name': 'deck',
      'language': 'en',
      'difficulty': 'beginner',
      'rolePlay': '',
      'explanationRolePlay': '',
      'listCards': [card],
    };
    final root = await Directory.systemTemp.createTemp('voice-test-');
    addTearDown(() => root.delete(recursive: true));
    final clips = await Clips.open('test', root: root);
    expect(await stageAudio(EuyDeckModel.fromJson(data), clips), isEmpty);
    card['audio'] = {
      'mime': 'audio/mp4',
      'bytes': maxClipBytes + 1,
      'dataBase64': '',
    };
    expect(EuyDeckModel.fromJson(data).invalidAudioVersion, isTrue);
    data['audioVersion'] = 1;
    final deck = EuyDeckModel.fromJson(data);
    expect(deck.listCards.single.translation, 'hello');
    await expectLater(stageAudio(deck, clips), throwsA(isA<InvalidAudio>()));
    expect(await clips.dir.exists(), isFalse);
    expect(clips.resolve('../escape.m4a'), isNull);
  });
}
