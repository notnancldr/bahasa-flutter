import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'voice_catalog.dart';

/// Only one Flashcard may own the native player and OS callbacks.
class PlaybackStatus {
  static int _serial = 0;
  static PlaybackStatus? _owner;
  static FlutterTts? _engine;
  static Future<void> _stopping = Future.value();
  final int id = ++_serial;
  final ValueChanged<bool> onPlaying;
  PlaybackStatus(this.onPlaying);
  bool get current => identical(_owner, this);
  bool _native = false;

  Future<void> take() async {
    _owner?.release();
    _owner = this;
    await _stopping;
    if (!current) return;
    audioBridge.setMethodCallHandler((call) async {
      if (current && _native && call.arguments == id) {
        onPlaying(call.method == 'started');
        if (call.method != 'started') _native = false;
      }
    });
  }

  Future<void> playFile(String path) async {
    if (!current) return;
    _native = true;
    await audioBridge.invokeMethod<void>('play', {'path': path, 'session': id});
  }

  FlutterTts device() {
    _native = false;
    final engine = _engine ??= FlutterTts();
    bool started = false;
    void finish() {
      if (current && started) {
        started = false;
        onPlaying(false);
      }
    }

    engine.setStartHandler(() {
      if (current) {
        started = true;
        onPlaying(true);
      }
    });
    engine.setCompletionHandler(finish);
    engine.setCancelHandler(finish);
    engine.setPauseHandler(finish);
    engine.setErrorHandler((_) => finish());
    return engine;
  }

  void release() {
    if (!current) return;
    _owner = null;
    audioBridge.setMethodCallHandler(null);
    _engine?.setStartHandler(() {});
    _engine?.setCompletionHandler(() {});
    _engine?.setCancelHandler(() {});
    _engine?.setPauseHandler(() {});
    _engine?.setErrorHandler((_) {});
    _stopping = _stopping.then((_) async {
      try {
        await audioBridge.invokeMethod<void>('stop');
      } catch (_) {
        // The native player may already have been released.
      }
      try {
        await _engine?.stop();
      } catch (_) {
        // Stopping the OS engine is best effort during teardown.
      }
    });
  }
}
