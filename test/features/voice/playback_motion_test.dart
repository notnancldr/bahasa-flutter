import 'package:bahasa/features/voice/playback_status.dart';
import 'package:bahasa/features/voice/speaker.dart';
import 'package:bahasa/features/voice/voice_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('native events only affect the current playback session', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(audioBridge, (call) async {
      calls.add(call);
      return null;
    });
    final events = <bool>[];
    final first = PlaybackStatus(events.add);
    final second = PlaybackStatus(events.add);
    addTearDown(() async {
      first.release();
      second.release();
      await messenger.platformMessagesFinished;
      messenger.setMockMethodCallHandler(audioBridge, null);
    });
    Future<void> send(String event, int id) async {
      await messenger.handlePlatformMessage(
        audioBridge.name,
        audioBridge.codec.encodeMethodCall(MethodCall(event, id)),
        null,
      );
    }

    await first.take();
    await first.playFile('a');
    expect(events, isEmpty);
    await second.take();
    await second.playFile('b');
    expect(calls.map((c) => c.method), ['play', 'stop', 'play']);
    expect(calls.last.arguments['session'], second.id);
    await send('started', first.id);
    expect(events, isEmpty);
    await send('started', second.id);
    await send('stopped', first.id);
    expect(events, [true]);
    await send('completed', second.id);
    await send('started', second.id);
    expect(events, [true, false]);
  });

  testWidgets('equalizer stops on mute, reduced motion and disposal', (
    tester,
  ) async {
    Widget glyph({
      bool playing = true,
      bool reduced = false,
      bool visible = true,
    }) => Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: TickerMode(
          enabled: visible,
          child: Center(child: SpeakerGlyph(playing: playing)),
        ),
      ),
    );

    await tester.pumpWidget(glyph());
    await tester.pump(const Duration(milliseconds: 80));
    final bars = find.descendant(
      of: find.byKey(const ValueKey('speaking')),
      matching: find.byType(Container),
    );
    expect(bars, findsNWidgets(3));
    final initial = tester.getSize(bars.first);
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getSize(bars.first), isNot(initial));

    await tester.pumpWidget(glyph(visible: false));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(glyph(reduced: true));
    expect(find.byIcon(Icons.graphic_eq), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);

    await tester.pumpWidget(glyph());
    await tester.pumpWidget(glyph(playing: false));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
    expect(bars, findsNothing);
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(glyph());
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
  });
}
