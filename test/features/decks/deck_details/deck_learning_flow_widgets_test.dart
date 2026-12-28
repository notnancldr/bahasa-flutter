import 'package:bahasa/core/theme/app_theme.dart';
import 'package:bahasa/features/decks/deck_details/domain/entities/deck_card_item.dart';
import 'package:bahasa/features/decks/deck_details/domain/entities/deck_details_data.dart';
import 'package:bahasa/features/decks/deck_details/presentation/widgets/deck_game_buttons_row.dart';
import 'package:bahasa/features/decks/deck_details/presentation/widgets/deck_learning_status_card.dart';
import 'package:bahasa/features/decks/domain/entities/deck_item.dart';
import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.dark,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('id'),
  home: Scaffold(body: child),
);

void main() {
  testWidgets('locked deck prioritizes Flashcard and exposes a bypass', (
    tester,
  ) async {
    var flashcardStarts = 0;
    var bypassStarts = 0;
    await tester.pumpWidget(
      _app(
        DeckGameButtonsRow(
          quizLocked: true,
          lockedHint: 'Pelajari minimal 1 batch kartu dulu',
          onPlayFlashcard: () => flashcardStarts++,
          onBypass: () => bypassStarts++,
          onPlayQuiz: () {},
        ),
      ),
    );

    final quizButton = find.widgetWithText(FilledButton, 'Mainkan\nQuiz');
    final flashcardButton = find.widgetWithText(
      FilledButton,
      'Mainkan\nFlash Card',
    );
    expect(tester.widget<FilledButton>(quizButton).onPressed, isNull);
    expect(tester.widget<FilledButton>(flashcardButton).onPressed, isNotNull);
    expect(find.text('Pelajari minimal 1 batch kartu dulu'), findsOneWidget);

    await tester.tap(flashcardButton);
    await tester.tap(find.text('Saya sudah paham beberapa kartu'));
    expect(flashcardStarts, 1);
    expect(bypassStarts, 1);
  });

  testWidgets('status card reports learned count and all three stages', (
    tester,
  ) async {
    const data = DeckDetailsData(
      deck: DeckItem(
        id: 'd1',
        name: 'Japanese',
        language: 'ja',
        difficulty: 'beginner',
        activeTime: 0,
        createdAt: 0,
        updatedAt: 0,
      ),
      cards: [
        DeckCardItem(
          idCard: 'new',
          defaultLanguage: 'hello',
          translation: 'konnichiwa',
          phoneticLang: '',
          additionalContext: '',
          reps: 0,
          correctAnswer: 0,
          finalScore: 0,
        ),
        DeckCardItem(
          idCard: 'learning',
          defaultLanguage: 'thanks',
          translation: 'arigatou',
          phoneticLang: '',
          additionalContext: '',
          reps: 1,
          correctAnswer: 0,
          finalScore: 0,
          studyStatus: CardStudyStatus.learning,
        ),
        DeckCardItem(
          idCard: 'mastered-1',
          defaultLanguage: 'yes',
          translation: 'hai',
          phoneticLang: '',
          additionalContext: '',
          reps: 2,
          correctAnswer: 2,
          finalScore: 100,
          studyStatus: CardStudyStatus.mastered,
        ),
      ],
      streakCount: 0,
      accuracyPercent: 0,
    );

    await tester.pumpWidget(_app(const DeckLearningStatusCard(data: data)));

    expect(find.text('2/3 dipelajari'), findsOneWidget);
    expect(find.text('Baru · 1'), findsOneWidget);
    expect(find.text('Dipelajari · 1'), findsOneWidget);
    expect(find.text('Dikuasai · 1'), findsOneWidget);
  });
}
