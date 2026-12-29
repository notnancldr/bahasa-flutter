import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bahasa/core/storage/sqlite_platform.dart';
import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/core/utils/main_db_loader.dart';
import 'package:crypto/crypto.dart';

import 'voice_catalog.dart';

const maxClipBytes = 256 * 1024;
String fingerprint(String value) =>
    sha256.convert(utf8.encode(value)).toString();

Future<Map<String, dynamic>?> deckInfo(
  String id, {
  Directory? directory,
}) async {
  DeckDbLoader.validateId(id);
  final db = await const MainDbLoader().openDatabase(
    overrideDirectory: directory,
  );
  try {
    final row = db.select(
      'SELECT id,name,language,difficulty,rolePlay,explanationRolePlay FROM decks WHERE id=?',
      [id],
    ).firstOrNull;
    return row == null ? null : Map<String, dynamic>.from(row);
  } finally {
    db.close();
  }
}

class Clips {
  final Directory dir;
  Clips._(this.dir);
  static Future<Clips> open(String deck, {Directory? root}) async {
    DeckDbLoader.validateId(deck);
    final path = Directory(
      '${(root ?? await voiceRoot()).path}/deck_audio/$deck',
    );
    if (await FileSystemEntity.isLink(path.path)) throw const FormatException();
    return Clips._(path);
  }

  // Flashcard has already opened this deck. Skip schema creation and
  // study-history backfills on the latency-sensitive playback path.
  Future<File?> forCard(String deck, String card, String text) async {
    final path = await const DeckDbLoader().databasePath(deck);
    if (!await File(path).exists()) return null;
    final db = await openStore(path);
    try {
      final row = db.select(
        'SELECT audioPath FROM cards WHERE idCard=? AND translation=?',
        [card, text],
      ).firstOrNull;
      return await ready(row?['audioPath']);
    } finally {
      db.close();
    }
  }

  File? resolve(Object? name) {
    if (name is! String || !RegExp(r'^[0-9a-f]{64}\.m4a$').hasMatch(name)) {
      return null;
    }
    return File('${dir.path}/$name');
  }

  Future<File?> ready(Object? name) async {
    final f = resolve(name);
    if (f == null ||
        await FileSystemEntity.type(f.path, followLinks: false) !=
            FileSystemEntityType.file) {
      return null;
    }
    final size = await f.length();
    return size > 0 && size <= maxClipBytes ? f : null;
  }

  Future<void> clean(Set<String> keep) async {
    if (!await dir.exists()) return;
    await for (final file in dir.list(followLinks: false)) {
      final name = file.uri.pathSegments.last;
      if (file is File &&
          !keep.contains(name.replaceFirst(RegExp(r'\.credit$'), ''))) {
        await file.delete();
      }
    }
  }

  Future<String> put(
    String seed,
    String credit, {
    Uint8List? bytes,
    Float32List? pcm,
    int? rate,
  }) async {
    final name = '${fingerprint(seed)}.m4a';
    final file = resolve(name)!;
    await dir.create(recursive: true);
    final tmp = File('${file.path}.part.m4a');
    try {
      if (bytes != null) await tmp.writeAsBytes(bytes, flush: true);
      final valid = await audioBridge.invokeMethod<bool>(
        bytes != null ? 'validate' : 'encode',
        {'path': tmp.path, 'pcm': ?pcm, 'rate': ?rate},
      );
      if (valid != true || await tmp.length() > maxClipBytes) {
        throw const FormatException();
      }
      await File('${file.path}.credit').writeAsString(credit, flush: true);
      await tmp.rename(file.path);
      return name;
    } finally {
      if (await tmp.exists()) await tmp.delete();
    }
  }
}

Future<void> deleteClips(String id) async {
  final clips = await Clips.open(id);
  if (await clips.dir.exists()) await clips.dir.delete(recursive: true);
}
