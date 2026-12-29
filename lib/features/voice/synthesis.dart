import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'voice_model.dart';

/// One request at a time. The UI isolate encodes and commits each clip before
/// requesting the next one, so PCM never accumulates across a deck.
class Synthesis {
  final ReceivePort _port = ReceivePort();
  late final _messages = StreamIterator<dynamic>(_port);
  SendPort? _worker;
  Isolate? _isolate;
  Future<void> start(VoiceModel model, String root) async {
    _isolate = await Isolate.spawn(
      _run,
      (_port.sendPort, model, root),
      onExit: _port.sendPort,
      onError: _port.sendPort,
    );
    if (!await _messages.moveNext().timeout(const Duration(minutes: 2)) ||
        _messages.current is! SendPort) {
      throw const FormatException();
    }
    _worker = _messages.current;
  }

  Future<(Float32List, int)> speak(String text) async {
    if (text.trim().isEmpty || text.length > 300) throw const FormatException();
    _worker!.send(text);
    if (!await _messages.moveNext().timeout(const Duration(minutes: 2))) {
      throw const FormatException();
    }
    final response = _messages.current;
    if (response is! (Float32List, int)) throw const FormatException();
    return response;
  }

  Future<void> close() async {
    _worker?.send(null);
    if (_worker != null) {
      try {
        await _messages.moveNext().timeout(const Duration(seconds: 5));
      } catch (_) {
        // A stopped worker may never reply; the isolate is killed below.
      }
    }
    _isolate?.kill();
    await _messages.cancel();
    _port.close();
  }

  static Future<void> _run((SendPort, VoiceModel, String) args) async {
    final (reply, m, root) = args;
    sherpa.initBindings();
    final net = '$root/model.onnx',
        tokens = '$root/tokens.txt',
        data = '$root/espeak-ng-data',
        voices = '$root/voices.bin';
    final config = switch (m.family) {
      'kitten' => sherpa.OfflineTtsModelConfig(
        debug: false,
        kitten: sherpa.OfflineTtsKittenModelConfig(
          model: net,
          tokens: tokens,
          dataDir: data,
          voices: voices,
        ),
      ),
      'kokoro' => sherpa.OfflineTtsModelConfig(
        debug: false,
        kokoro: sherpa.OfflineTtsKokoroModelConfig(
          model: net,
          tokens: tokens,
          dataDir: data,
          voices: voices,
        ),
      ),
      _ => sherpa.OfflineTtsModelConfig(
        debug: false,
        vits: sherpa.OfflineTtsVitsModelConfig(
          model: net,
          tokens: tokens,
          dataDir: data,
        ),
      ),
    };
    final tts = sherpa.OfflineTts(sherpa.OfflineTtsConfig(model: config));
    final inbox = ReceivePort();
    reply.send(inbox.sendPort);
    try {
      await for (final text in inbox) {
        if (text == null) break;
        try {
          final audio = tts.generate(text: text, sid: m.speaker);
          if (audio.samples.isEmpty ||
              audio.samples.length > audio.sampleRate * 29) {
            throw const FormatException();
          }
          reply.send((audio.samples, audio.sampleRate));
        } catch (_) {
          reply.send(false);
        }
      }
    } finally {
      tts.free();
      inbox.close();
    }
  }
}
