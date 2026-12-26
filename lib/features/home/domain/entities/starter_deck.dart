import 'package:bahasa/core/utils/random_char.dart';
import 'package:bahasa/features/decks/import_deck/domain/entities/euy_card.dart';
import 'package:bahasa/features/decks/import_deck/domain/entities/euy_deck.dart';

/// The preview and the saved lesson use the same bilingual content.
abstract final class StarterDeck {
  static const phrases = [
    (id: 'Selamat pagi', en: 'Good morning'),
    (id: 'Apa kabar?', en: 'How are you?'),
    (id: 'Senang bertemu denganmu', en: 'Nice to meet you'),
    (id: 'Terima kasih', en: 'Thank you'),
    (id: 'Sampai jumpa', en: 'See you later'),
  ];

  static EuyDeck create({required bool learnEnglish, required String title}) {
    return EuyDeck(
      id: 'starter_${randomChar(16)}',
      name: title,
      language: learnEnglish ? 'en' : 'id',
      difficulty: 'beginner',
      rolePlay: '',
      explanationRolePlay: title,
      listCards: [
        for (final (index, phrase) in phrases.indexed)
          EuyCard(
            idCard: 'phrase_$index',
            defaultLanguage: learnEnglish ? phrase.id : phrase.en,
            translation: learnEnglish ? phrase.en : phrase.id,
            phoneticLang: '',
            additionalContext: '',
            reps: 0,
            correctAnswer: 0,
            finalScore: 0,
          ),
      ],
    );
  }
}
