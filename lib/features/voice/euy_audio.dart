import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/random_char.dart';
import 'package:bahasa/features/decks/import_deck/data/datasources/euy_file_data_source.dart';
import 'package:bahasa/features/decks/import_deck/domain/entities/euy_deck.dart';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import 'clips.dart';
import 'voice_catalog.dart';

class InvalidAudio implements Exception {}

class DuplicateDeck implements Exception {}

class TooLarge implements Exception {}

// Follow the ISO BMFF box boundaries rather than scanning compressed samples
// for strings. Only accept the single local audio track our encoders produce.
void _checkM4a(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final seen = <String>{};
  const containers = {'moov', 'trak', 'mdia', 'minf', 'dinf', 'stbl'};
  void walk(int offset, int end) {
    while (offset < end) {
      if (end - offset < 8) throw InvalidAudio();
      var size = data.getUint32(offset);
      final type = String.fromCharCodes(bytes, offset + 4, offset + 8);
      var body = offset + 8;
      if (size == 1) {
        if (end - body < 8 || data.getUint32(body) != 0) throw InvalidAudio();
        size = data.getUint32(body + 4);
        body += 8;
      }
      final next = offset + size;
      if (next < body || next > end) throw InvalidAudio();
      if (containers.contains(type)) {
        if (!seen.add(type)) throw InvalidAudio();
        walk(body, next);
      } else if (type == 'dref') {
        if (!seen.add(type) ||
            next - body != 20 ||
            data.getUint32(body + 4) != 1 ||
            data.getUint32(body + 8) != 12 ||
            data.getUint32(body + 12) != 0x75726c20 ||
            data.getUint32(body + 16) != 1) {
          throw InvalidAudio();
        }
      } else if (type == 'stsd') {
        if (!seen.add(type) ||
            next - body < 24 ||
            data.getUint32(body + 4) != 1 ||
            data.getUint32(body + 12) != 0x6d703461 ||
            data.getUint16(body + 22) != 1) {
          throw InvalidAudio();
        }
      } else if (type == 'mdat') {
        seen.add(type);
      }
      offset = next;
    }
  }

  walk(0, bytes.length);
  if (!seen.containsAll({...containers, 'mdat', 'dref', 'stsd'})) {
    throw InvalidAudio();
  }
}

Future<Map<String, String>> stageAudio(EuyDeck deck, Clips clips) async {
  final paths = <String, String>{};
  int decoded = 0;
  if (deck.invalidAudioVersion) throw InvalidAudio();
  for (final card in deck.listCards) {
    final audio = card.audio;
    if (audio == null) continue;
    try {
      if (audio is! Map ||
          audio['mime'] != 'audio/mp4' ||
          audio['bytes'] is! int ||
          audio['bytes'] < 1 ||
          audio['bytes'] > maxClipBytes) {
        throw InvalidAudio();
      }
      final encoded = audio['dataBase64'] as String;
      decoded += audio['bytes'] as int;
      if (decoded > EuyFileDataSourceImpl.maxBytes ||
          encoded.length != 4 * (((audio['bytes'] as int) + 2) ~/ 3)) {
        throw InvalidAudio();
      }
      final bytes = base64Decode(encoded);
      final credit = (audio['attribution'] ?? '') as String;
      if (bytes.length != audio['bytes'] ||
          bytes.length < 16 ||
          base64Encode(bytes) != encoded ||
          sha256.convert(bytes).toString() != audio['sha256'] ||
          credit.length > 500 ||
          ascii.decode(bytes.sublist(4, 8)) != 'ftyp') {
        throw InvalidAudio();
      }
      _checkM4a(bytes);
      paths[card.idCard] = await clips.put(
        jsonEncode([
          card.idCard,
          card.translation,
          deck.language,
          audio['sha256'],
          randomChar(12),
        ]),
        credit,
        bytes: bytes,
      );
    } catch (_) {
      throw InvalidAudio();
    }
  }
  return paths;
}

Future<(Uint8List, int)> exportDeck(String id, {required bool audio}) async {
  final meta = (await deckInfo(id))!;
  for (final k in ['rolePlay', 'explanationRolePlay']) {
    meta[k] ??= '';
  }
  final clips = await Clips.open(id);
  final db = await const DeckDbLoader().openDeckDatabase(id);
  final tmp = File(
    '${(await getTemporaryDirectory()).path}/${randomChar(24)}.euy',
  );
  var count = 0, length = 0;
  try {
    final output = await tmp.open(mode: FileMode.write);
    Future<void> write(String value) async {
      final bytes = utf8.encode(value);
      length += bytes.length;
      if (length > EuyFileDataSourceImpl.maxBytes) throw TooLarge();
      await output.writeFrom(bytes);
    }

    try {
      final header = jsonEncode(meta);
      await write('${header.substring(0, header.length - 1)},"listCards":[');
      var first = true;
      final stmt = db.prepare(
        'SELECT idCard,defaultLanguage,translation,phoneticLang,additionalContext,reps,correctAnswer,finalScore,audioPath FROM cards ORDER BY rowid',
      );
      try {
        final cursor = stmt.selectCursor();
        while (cursor.moveNext()) {
          final card = Map<String, dynamic>.from(cursor.current);
          final name = card.remove('audioPath');
          for (final k in ['phoneticLang', 'additionalContext']) {
            card[k] ??= '';
          }
          if (audio && name != null) {
            final file = await clips.ready(name);
            if (file != null) {
              final clip = await _portableClip(file);
              if (clip != null) {
                card['audio'] = clip;
                count++;
              }
            }
          }
          await write('${first ? '' : ','}${jsonEncode(card)}');
          first = false;
        }
      } finally {
        stmt.close();
      }
      await write(count == 0 ? ']}' : '],"audioVersion":1}');
    } finally {
      await output.close();
    }
    return (await tmp.readAsBytes(), count);
  } finally {
    db.close();
    if (await tmp.exists()) await tmp.delete();
  }
}

Future<Map<String, Object>?> _portableClip(File file) async {
  try {
    final bytes = await file.readAsBytes();
    _checkM4a(bytes);
    if (await audioBridge.invokeMethod<bool>('validate', {'path': file.path}) !=
        true) {
      return null;
    }
    final credit = File('${file.path}.credit');
    return {
      'mime': 'audio/mp4',
      'bytes': bytes.length,
      'sha256': sha256.convert(bytes).toString(),
      'dataBase64': base64Encode(bytes),
      if (await credit.exists()) 'attribution': await credit.readAsString(),
    };
  } catch (_) {
    return null;
  }
}
