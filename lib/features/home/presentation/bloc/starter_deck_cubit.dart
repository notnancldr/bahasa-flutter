import 'package:bahasa/features/decks/import_deck/domain/usecases/import_euy_deck_usecase.dart';
import 'package:bahasa/features/home/domain/entities/starter_deck.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum StarterDeckStatus { ready, saving, failed, saved }

class StarterDeckCubit extends Cubit<StarterDeckStatus> {
  StarterDeckCubit(this._save) : super(StarterDeckStatus.ready);
  final ImportEuyDeckUseCase _save;

  Future<String?> start({
    required bool learnEnglish,
    required String title,
  }) async {
    if (state == StarterDeckStatus.saving || state == StarterDeckStatus.saved) {
      return null;
    }
    emit(StarterDeckStatus.saving);
    try {
      final deck = StarterDeck.create(learnEnglish: learnEnglish, title: title);
      await _save(deck);
      if (!isClosed) emit(StarterDeckStatus.saved);
      return deck.id;
    } catch (_) {
      if (!isClosed) emit(StarterDeckStatus.failed);
      return null;
    }
  }
}
