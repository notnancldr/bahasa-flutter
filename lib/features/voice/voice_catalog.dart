import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart' as digest;
import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'voice_model.dart';

const audioBridge = MethodChannel('basa/voice');
Future<Directory> voiceRoot() async =>
    Directory('${(await getApplicationSupportDirectory()).path}/basa_voice')
        .create(recursive: true);

class VoiceCatalog {
  static const endpoint = String.fromEnvironment('BASA_VOICE_MANIFEST');
  static const publicKey = String.fromEnvironment('BASA_VOICE_PUBLIC_KEY');
  final models = <VoiceModel>[];
  final cache = <String, DateTime>{};
  int revision = 0;
  late Directory root;
  HttpClient? _download;
  void cancel() => _download?.close(force: true);

  void _load(String body) {
    final json = jsonDecode(body);
    if (json['schemaVersion'] != 1 || (json['revision'] as int) <= revision) {
      return;
    }
    final next = (json['models'] as List).map((m) => VoiceModel(m)).toList();
    if (next.isEmpty ||
        next.length > 256 ||
        next.map((m) => m.id).toSet().length != next.length) {
      throw const FormatException();
    }
    models
      ..clear()
      ..addAll(next);
    revision = json['revision'];
  }

  Future<void> _signed(String envelope) async {
    final json = jsonDecode(envelope);
    final bytes = base64Decode(json['payload']);
    final signature = Signature(
      base64Decode(json['signature']),
      publicKey: SimplePublicKey(
        base64Decode(publicKey),
        type: KeyPairType.ed25519,
      ),
    );
    if (!await Ed25519().verify(bytes, signature: signature)) {
      throw const FormatException();
    }
    _load(utf8.decode(bytes));
  }

  Future<void> init() async {
    root = await voiceRoot();
    _load(await rootBundle.loadString('assets/voices.json'));
    final file = File('${root.path}/catalog.json');
    if (publicKey.isNotEmpty && await file.exists()) {
      try {
        await _signed(await file.readAsString());
      } catch (_) {
        // Keep the bundled catalog if the cached signature is invalid.
      }
    }
    await for (final f in root.list(followLinks: false)) {
      if (f.path.endsWith('.part')) {
        await f.delete(recursive: true);
        continue;
      }
      if (f is! Directory || !f.path.endsWith('.model')) continue;
      final key = f.uri.pathSegments
          .where((s) => s.isNotEmpty)
          .last
          .replaceFirst(RegExp(r'\.model$'), '');
      final marker = File('${f.path}/.ready');
      if (!await marker.exists() ||
          !models.any((m) => m.key == key) ||
          DateTime.now().difference(await marker.lastModified()).inDays >= 7) {
        await f.delete(recursive: true);
      } else if (await _intact(f, models.firstWhere((m) => m.key == key))) {
        cache[key] = await marker.lastModified();
      } else {
        await f.delete(recursive: true);
      }
    }
  }

  Future<void> refresh() async {
    if (endpoint.isEmpty || publicKey.isEmpty) return;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final uri = Uri.parse(endpoint);
      if (!uri.isScheme('https') || uri.userInfo.isNotEmpty) return;
      final req = await client.getUrl(uri);
      req.followRedirects = false;
      final response = await req.close().timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return;
      final data = BytesBuilder(copy: false);
      await for (final chunk in response.timeout(const Duration(seconds: 8))) {
        if (data.length + chunk.length > 512 * 1024) return;
        data.add(chunk);
      }
      final envelope = utf8.decode(data.takeBytes());
      final old = revision;
      await _signed(envelope);
      if (revision > old) {
        final tmp = File('${root.path}/catalog.part');
        await tmp.writeAsString(envelope, flush: true);
        await tmp.rename('${root.path}/catalog.json');
      }
    } finally {
      client.close(force: true);
    }
  }

  Directory folder(VoiceModel m) => Directory('${root.path}/${m.key}.model');
  Future<void> remove(VoiceModel m) async {
    final dir = folder(m);
    if (await dir.exists()) await dir.delete(recursive: true);
    cache.remove(m.key);
  }

  Future<bool> _intact(Directory dir, VoiceModel model) async {
    try {
      if (await File('${dir.path}/.ready').readAsString() != model.hash) {
        return false;
      }
      for (final name in [
        'model.onnx',
        'tokens.txt',
        'espeak-ng-data/phondata',
        if (model.tier != 2) 'voices.bin',
      ]) {
        if (await File('${dir.path}/$name').length() == 0) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Directory> install(
    VoiceModel m,
    bool Function() cancelled,
    void Function(double) progress,
  ) async {
    final dir = folder(m);
    if (cache.containsKey(m.key) && !await _intact(dir, m)) await remove(m);
    if (cache.containsKey(m.key)) {
      await File('${dir.path}/.ready').setLastModified(DateTime.now());
      cache[m.key] = DateTime.now();
      return dir;
    }
    final tmp = Directory('${root.path}/${m.key}.part');
    if (await tmp.exists()) await tmp.delete(recursive: true);
    await tmp.create();
    final client = _download = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      var url = m.url;
      for (int hop = 0; ; hop++) {
        if (cancelled() ||
            hop > 4 ||
            !url.isScheme('https') ||
            url.userInfo.isNotEmpty ||
            ![
              m.url.host,
              'release-assets.githubusercontent.com',
              'objects.githubusercontent.com',
            ].contains(url.host)) {
          throw const FormatException();
        }
        final req = await client.getUrl(url);
        req.followRedirects = false;
        final res = await req.close().timeout(const Duration(seconds: 30));
        if (res.isRedirect) {
          url = url.resolve(res.headers.value('location')!);
          await res.drain<void>().timeout(const Duration(seconds: 10));
          continue;
        }
        if (res.statusCode != 200 ||
            (res.contentLength >= 0 && res.contentLength != m.size)) {
          throw const FormatException();
        }
        final file = File('${tmp.path}/archive.bz2');
        final out = file.openWrite();
        int bytes = 0;
        try {
          await out.addStream(
            res.timeout(const Duration(seconds: 30)).map((chunk) {
              bytes += chunk.length;
              if (cancelled() || bytes > m.size) throw const FormatException();
              progress(bytes / m.size);
              return chunk;
            }),
          );
        } finally {
          await out.close();
        }
        if (bytes != m.size ||
            (await digest.sha256.bind(file.openRead()).first).toString() !=
                m.hash ||
            cancelled()) {
          throw const FormatException();
        }
        await unpackVoice(file.path, tmp.path, m);
        await file.delete();
        if (cancelled()) throw const FormatException();
        await File('${tmp.path}/.ready').writeAsString(m.hash, flush: true);
        await tmp.rename(dir.path);
        cache[m.key] = DateTime.now();
        return dir;
      }
    } finally {
      client.close(force: true);
      _download = null;
      if (await tmp.exists()) await tmp.delete(recursive: true);
    }
  }
}

Future<void> unpackVoice(String archive, String dest, VoiceModel model) =>
    Isolate.run(() {
      final input = InputFileStream(archive);
      final tar = OutputFileStream('$dest/package.tar');
      try {
        if (!BZip2Decoder().decodeStream(
          input,
          tar,
          verify: true,
          maxOutputSize: model.installed + 16 * 1024 * 1024,
        )) {
          throw const FormatException();
        }
      } finally {
        input.closeSync();
        tar.closeSync();
      }
      final stream = InputFileStream('$dest/package.tar');
      final paths = <String>{};
      var bytes = 0;
      try {
        TarDecoder().decodeStream(
          stream,
          verify: true,
          keepEntries: false,
          callback: (entry) {
            if (entry.isSymbolicLink) throw const FormatException();
            if (!entry.isFile) return;
            final parts = entry.name.split('/');
            if (parts.length < 2 ||
                parts.any(
                  (s) =>
                      s.isEmpty ||
                      s == '.' ||
                      s == '..' ||
                      s.contains('\\') ||
                      s.contains(':') ||
                      s.contains('\x00'),
                )) {
              throw const FormatException();
            }
            final path = parts.skip(1).join('/');
            bytes += entry.size;
            if (bytes > model.installed + 8000000 ||
                paths.length >= 4096 ||
                !paths.add(path)) {
              throw const FormatException();
            }
            if (!path.startsWith('espeak-ng-data/') &&
                !path.endsWith('.onnx') &&
                !model.assets.contains(path)) {
              return;
            }
            final f = File('$dest/$path');
            f.parent.createSync(recursive: true);
            final out = OutputFileStream(f.path);
            try {
              entry.writeContent(out);
            } finally {
              out.closeSync();
            }
          },
        );
      } finally {
        stream.closeSync();
        File('$dest/package.tar').deleteSync();
      }
      final network = paths.singleWhere((p) => p.endsWith('.onnx'));
      if (network != 'model.onnx') {
        File('$dest/$network').renameSync('$dest/model.onnx');
      }
      for (final asset in model.assets) {
        if (asset == '*.onnx') continue;
        if (asset == 'espeak-ng-data'
            ? !Directory('$dest/$asset').existsSync()
            : !File('$dest/$asset').existsSync()) {
          throw const FormatException();
        }
      }
    });
