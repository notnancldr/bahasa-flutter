import 'package:bahasa/features/decks/generate_deck/presentation/widgets/chunk_progress_card.dart';
import 'package:bahasa/core/theme/app_theme.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/features/decks/generate_deck/presentation/bloc/generate_deck_state.dart';
import 'package:bahasa/features/decks/generate_deck/presentation/pages/generate_deck_page.dart';
import 'package:bahasa/features/decks/generate_deck/presentation/widgets/deck_generation_progress_view.dart';
import 'package:bahasa/features/decks/generate_deck/presentation/widgets/deck_generation_review_step.dart';
import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget page) => MaterialApp(
  locale: const Locale('en'),
  theme: AppTheme.dark,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: page,
);

void main() {
  testWidgets('model retries keep one label and a fallback fades once', (
    tester,
  ) async {
    Widget label(String id) => _app(Scaffold(body: ModelLabel(id)));
    await tester.pumpWidget(label('first'));
    await tester.pumpWidget(label('first'));
    expect(find.text('first'), findsOneWidget);
    await tester.pumpWidget(label('next'));
    await tester.pump(const Duration(milliseconds: 90));
    expect(find.text('first'), findsOneWidget);
    expect(find.text('next'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump();
    expect(find.text('first'), findsNothing);
    expect(find.text('next'), findsOneWidget);
  });

  testWidgets('a restored draft starts at its saved count', (tester) async {
    Widget count(int n) => _app(
      Scaffold(
        body: GenerationCount(count: n, builder: (v) => Text('cards $v')),
      ),
    );
    await tester.pumpWidget(count(25));
    expect(find.text('cards 25'), findsOneWidget);
    await tester.pumpWidget(count(37));
    await tester.pump(const Duration(milliseconds: 75));
    expect(find.text('cards 25'), findsNothing);
    expect(find.text('cards 37'), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('cards 37'), findsOneWidget);
  });

  testWidgets('skipped AI shows setup before asking for deck information', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'app_ai_model_preference': 'disabled',
    });
    await tester.pumpWidget(_app(const GenerateDeckPage()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Connect an API key'), findsOneWidget);
    expect(find.text('AI Processing Mode'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets(
    'compact review validates the count and submits custom and preset targets',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final count = TextEditingController(text: '50');
      addTearDown(count.dispose);
      final submitted = <int>[];
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: DeckGenerationReviewStep(
              state: const GenerateDeckWizardState(
                step: 4,
                name: 'Travel',
                language: 'en',
              ),
              countController: count,
              onEditStep: (_) {},
              onCreateDeck: submitted.add,
              onCancel: () {},
            ),
          ),
        ),
      );
      final field = find.byType(TextField);
      final create = find.text('Create Deck');
      for (final value in ['', '0', '-1', '1.5', 'abc']) {
        await tester.enterText(field, value);
        await tester.pumpAndSettle();
        expect(find.textContaining('Enter a whole number'), findsOneWidget);
        expect(
          tester
              .widget<EmbossedButton>(find.byType(EmbossedButton).first)
              .onPressed,
          isNull,
        );
      }
      await tester.enterText(field, '37');
      await tester.pumpAndSettle();
      await tester.tap(create);
      await tester.pumpAndSettle();
      final preset = find.widgetWithText(ChoiceChip, '25');
      await tester.ensureVisible(preset);
      await tester.pumpAndSettle();
      await tester.tap(preset);
      await tester.pumpAndSettle();
      expect(count.text, '25');
      await tester.tap(create);
      await tester.pump();
      expect(submitted, [37, 25]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'progress shows the selected total even while the keyboard closes',
    (tester) async {
      for (final collected in [0, 12]) {
        await tester.pumpWidget(
          _app(
            Scaffold(
              body: SizedBox(
                width: 320,
                height: 220,
                child: DeckGenerationProgressView(
                  collectedCards: collected,
                  totalCards: 37,
                  onRunInBackground: () {},
                ),
              ),
            ),
          ),
        );
        expect(find.text('Collected $collected / 37 cards'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
