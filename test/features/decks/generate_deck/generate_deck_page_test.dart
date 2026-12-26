import 'package:bahasa/core/theme/app_theme.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/features/decks/generate_deck/presentation/bloc/generate_deck_state.dart';
import 'package:bahasa/features/decks/generate_deck/presentation/pages/generate_deck_page.dart';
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
  testWidgets('skipped AI shows setup before asking for deck information', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'app_ai_model_preference': 'disabled',
    });
    await tester.pumpWidget(_app(const GenerateDeckPage()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Select an AI model'), findsOneWidget);
    expect(find.text('AI Processing Mode'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets(
    'compact review follows the parent countdown and enables creation at reset',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var calls = 0;
      Widget review(String? time) => _app(
        Scaffold(
          body: DeckGenerationReviewStep(
            state: const GenerateDeckWizardState(
              step: 4,
              name: 'Travel',
              language: 'en',
            ),
            countdown: time,
            onEditStep: (_) {},
            onCreateDeck: () => calls++,
            onCancel: () {},
          ),
        ),
      );
      await tester.pumpWidget(review('0:00:03'));
      expect(find.textContaining('0:00:03'), findsOneWidget);
      expect(
        tester
            .widget<EmbossedButton>(find.byType(EmbossedButton).first)
            .onPressed,
        isNull,
      );
      await tester.pumpWidget(review(null));
      await tester.tap(find.text('Create Deck'));
      await tester.pump();
      expect(calls, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
