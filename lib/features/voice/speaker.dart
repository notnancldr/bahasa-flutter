import 'dart:io';
import 'dart:math' as math;

import 'package:bahasa/core/widgets/motion_scope.dart';
import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

import 'playback_status.dart';
import 'clips.dart';
import 'voice_model.dart';
import 'voice_jobs.dart';

class Speaker extends StatefulWidget {
  final String deck, id, text;
  const Speaker({
    super.key,
    required this.deck,
    required this.id,
    required this.text,
  });
  @override
  State<Speaker> createState() => _SpeakerState();
}

class _SpeakerState extends State<Speaker> with WidgetsBindingObserver {
  PlaybackStatus? session;
  bool playing = false;
  bool _current = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = ModalRoute.isCurrentOf(context) ?? true;
    if (_current && !visible) stop();
    _current = visible;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) stop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    session?.release();
    super.dispose();
  }

  void stop() {
    session?.release();
    session = null;
    if (mounted && playing) setState(() => playing = false);
  }

  Future<void> play() async {
    stop();
    final token = PlaybackStatus((value) {
      if (mounted && playing != value) setState(() => playing = value);
    });
    session = token;
    await token.take();
    if (!token.current) return;
    final w = widget;
    try {
      final file = await (await Clips.open(w.deck))
          .forCard(w.deck, w.id, w.text);
      if (!token.current) return;
      if (file != null) {
        await token.playFile(file.path);
        return;
      }
    } catch (_) {
      // Try installed device speech if the local clip cannot play.
    }
    if (!token.current) return;
    try {
      final lang = localeOf((await deckInfo(w.deck))!['language']);
      if (!token.current) return;
      if (w.text.trim().isEmpty || w.text.length > 300) {
        throw const FormatException();
      }
      final engine = token.device();
      final voices = await engine.getVoices as List;
      for (final v in voices.whereType<Map>()) {
        final locale = localeOf(v['locale']);
        if (locale != lang && !locale.startsWith('$lang-')) continue;
        if (Platform.isAndroid &&
            (!['0', 'false'].contains(v['network_required'].toString()) ||
                v['features'].toString().contains('notInstalled') ||
                await engine.isLanguageInstalled(v['locale']) != true)) {
          continue;
        }
        if (!token.current) return;
        if (await engine.setVoice({
              'name': v['name'],
              'locale': v['locale'],
              if (v['identifier'] != null) 'identifier': v['identifier'],
            }) !=
            1) {
          continue;
        }
        if (!token.current) return;
        if (await engine.speak(w.text) == 1) return;
      }
    } catch (_) {
      // The unavailable message below also covers OS speech failures.
    }
    if (mounted && token.current) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.voiceUnavailable)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context)!.voicePlay,
    onPressed: supportsVoice ? play : null,
    icon: SpeakerGlyph(playing: playing),
  );
}

class SpeakerGlyph extends StatelessWidget {
  const SpeakerGlyph({super.key, required this.playing});
  final bool playing;
  @override
  Widget build(BuildContext context) {
    final silent = MediaQuery.disableAnimationsOf(context);
    final icon = playing
        ? const Icon(Icons.graphic_eq, size: 21)
        : const Icon(Icons.volume_up_rounded, size: 21);
    if (silent) return icon;
    return SizedBox.square(
      dimension: 21,
      child: MotionLoop(
        enabled: playing,
        duration: const Duration(milliseconds: 320),
        builder: (context, t, _) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 160),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeOut,
          child: playing
              ? Row(
                  key: const ValueKey('speaking'),
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Container(
                        width: 3,
                        height:
                            21 *
                            (.6 + .35 * math.sin(2 * math.pi * (t + i / 3))),
                        decoration: BoxDecoration(
                          color: IconTheme.of(context).color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                  ],
                )
              : icon,
        ),
      ),
    );
  }
}
