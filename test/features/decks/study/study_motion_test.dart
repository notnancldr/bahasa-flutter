import 'package:bahasa/core/theme/app_theme.dart';
import 'package:bahasa/core/widgets/step_progress_header.dart';
import 'package:bahasa/features/decks/deck_details/domain/entities/deck_card_item.dart';
import 'package:bahasa/features/decks/study/presentation/widgets/flashcard_card_view.dart';
import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {bool reduced = false}) => MaterialApp(
  theme: AppTheme.dark,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('id'),
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(
        size: const Size(320, 640),
        disableAnimations: reduced,
      ),
      child: Center(
        child: SizedBox(width: 280, child: SingleChildScrollView(child: child)),
      ),
    ),
  ),
);

void main() {
  testWidgets(
    'flip keeps the layout stable and reduced motion settles immediately',
    (tester) async {
      final haptics = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      var taps = 0;
      Widget card(bool flipped, {bool reduced = false}) => _app(
        FlashcardCardView(
          card: const DeckCardItem(
            idCard: '1',
            defaultLanguage: 'Buku',
            translation: 'Book',
            phoneticLang: '',
            additionalContext: 'A book',
            reps: 0,
            correctAnswer: 0,
            finalScore: 0,
          ),
          isFlipped: flipped,
          onFlip: () => taps++,
        ),
        reduced: reduced,
      );
      await tester.pumpWidget(card(false));
      await tester.pump();
      final surface = find.byType(FlashcardCardView);
      final rect = tester.getRect(surface);
      await tester.tap(surface);
      expect(taps, 1);
      await tester.pumpWidget(card(true));
      await tester.pump(const Duration(milliseconds: 90));
      expect(tester.getRect(surface), rect);
      expect(haptics, ['HapticFeedbackType.selectionClick']);
      await tester.pumpWidget(card(true, reduced: true));
      expect(find.text('Buku').hitTestable(), findsOneWidget);
      expect(tester.getRect(surface), rect);
      await tester.pumpWidget(card(false, reduced: true));
      expect(find.text('Buku').hitTestable(), findsNothing);
      expect(haptics, hasLength(1));
      await tester.pumpWidget(card(false));
      await tester.pumpWidget(card(true));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'only the current batch segment sweeps, including a short batch',
    (tester) async {
      Widget bar(int index, {bool reduced = false}) => _app(
        StepProgressBar(current: index, total: 3, sweep: true),
        reduced: reduced,
      );
      final sweep = find.descendant(
        of: find.byType(StepProgressBar),
        matching: find.byType(FractionallySizedBox),
      );
      await tester.pumpWidget(bar(0));
      await tester.pump(const Duration(milliseconds: 110));
      expect(sweep, findsOneWidget);
      expect(
        tester.widget<FractionallySizedBox>(sweep).widthFactor,
        inExclusiveRange(0, 1),
      );
      await tester.pumpWidget(bar(1));
      expect(tester.widget<FractionallySizedBox>(sweep).widthFactor, 0);
      await tester.pump(const Duration(milliseconds: 230));
      expect(tester.widget<FractionallySizedBox>(sweep).widthFactor, 1);
      await tester.pumpWidget(bar(2, reduced: true));
      expect(sweep, findsNothing);
      expect(find.byKey(const ValueKey('stepindicator-2')), findsOneWidget);
    },
  );
}
