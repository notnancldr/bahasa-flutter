import 'package:bahasa/features/voice/euy_audio.dart';
import 'package:bahasa/core/utils/random_char.dart';

import '../../domain/entities/euy_deck.dart';
import '../../domain/entities/euy_card.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/import_deck_repository.dart';
import '../../domain/usecases/get_euy_file_property_usecase.dart';
import '../../domain/usecases/import_euy_deck_usecase.dart';
import '../../domain/usecases/validate_euy_file_usecase.dart';
import 'import_deck_event.dart';
import 'import_deck_state.dart';

/// BLoC orchestrating the deck import workflow.
class ImportDeckBloc extends Bloc<ImportDeckEvent, ImportDeckState> {
  final ImportDeckRepository repository;
  final GetEuyFilePropertyUseCase getFilePropertyUseCase;
  final ValidateEuyFileUseCase validateUseCase;
  final ImportEuyDeckUseCase importUseCase;
  final Duration stepDelay;

  ImportDeckBloc({
    required this.repository,
    GetEuyFilePropertyUseCase? getFilePropertyUseCase,
    required this.validateUseCase,
    required this.importUseCase,
    this.stepDelay = const Duration(milliseconds: 1200),
  }) : getFilePropertyUseCase =
           getFilePropertyUseCase ?? GetEuyFilePropertyUseCase(repository),
       super(const ImportPickerState()) {
    on<PickFileRequested>(_onPickFile);
    on<ClearSelectedFileRequested>(_onClearFile);
    on<AcceptImportChoice>((event, emit) async {
      final s = state;
      if (s is! ImportChoice) return;
      final d = s.deck;
      final deck = EuyDeck(
        id: s.duplicate ? randomChar(32) : d.id,
        name: d.name,
        language: d.language,
        difficulty: d.difficulty,
        rolePlay: d.rolePlay,
        explanationRolePlay: d.explanationRolePlay,
        invalidAudioVersion: s.duplicate && d.invalidAudioVersion,
        listCards: s.duplicate
            ? d.listCards
            : [
                for (final c in d.listCards)
                  EuyCard(
                    idCard: c.idCard,
                    defaultLanguage: c.defaultLanguage,
                    translation: c.translation,
                    phoneticLang: c.phoneticLang,
                    additionalContext: c.additionalContext,
                    reps: c.reps,
                    correctAnswer: c.correctAnswer,
                    finalScore: c.finalScore,
                  ),
              ],
      );
      emit(ImportImportingState(fileName: s.name));
      await _write(deck, s.name, s.size, emit);
    });
    on<StartImportProcessRequested>(_onStartImport);
    on<ConfirmImportCompleted>(_onConfirmCompleted);
  }

  Future<void> _onPickFile(
    PickFileRequested event,
    Emitter<ImportDeckState> emit,
  ) async {
    try {
      final path = event.customFilePath ?? await repository.pickEuyFile();
      if (path == null) return;

      final property = await getFilePropertyUseCase(path);

      emit(
        ImportPickerState(
          filePath: property.path,
          fileName: property.name,
          fileSizeFormatted: property.sizeFormatted,
        ),
      );
    } catch (e) {
      emit(ImportErrorState('File picker error: $e'));
    }
  }

  void _onClearFile(
    ClearSelectedFileRequested event,
    Emitter<ImportDeckState> emit,
  ) {
    emit(const ImportPickerState());
  }

  Future<void> _onStartImport(
    StartImportProcessRequested event,
    Emitter<ImportDeckState> emit,
  ) async {
    final current = state;
    if (current is! ImportPickerState || !current.hasFile) return;

    final path = current.filePath!;
    final name = current.fileName!;
    final initialSize = current.fileSizeFormatted ?? '';

    // 1. Verifying phase (~70%)
    emit(ImportVerifyingState(fileName: name, progress: 0.70));
    if (stepDelay > Duration.zero) {
      await Future.delayed(stepDelay);
    }

    final validation = await validateUseCase(path);
    if (!validation.isValid || validation.deck == null) {
      emit(
        ImportErrorState(validation.errorMessage ?? 'File format not valid.'),
      );
      return;
    }

    final deck = validation.deck!;

    // 2. Importing phase (~85%)
    emit(ImportImportingState(fileName: name, progress: 0.85));
    if (stepDelay > Duration.zero) {
      await Future.delayed(stepDelay);
    }

    await _write(
      deck,
      name,
      validation.fileSizeFormatted.isEmpty
          ? initialSize
          : validation.fileSizeFormatted,
      emit,
    );
  }

  Future<void> _write(
    EuyDeck deck,
    String name,
    String size,
    Emitter<ImportDeckState> emit,
  ) async {
    try {
      await importUseCase(deck);
      emit(
        ImportSuccessReviewState(
          deck: deck,
          fileName: name,
          fileSizeFormatted: size,
        ),
      );
    } on DuplicateDeck {
      emit(ImportChoice(deck, name, size, true));
    } on InvalidAudio {
      emit(ImportChoice(deck, name, size, false));
    } catch (_) {
      emit(const ImportErrorState('Could not save deck.'));
    }
  }

  void _onConfirmCompleted(
    ConfirmImportCompleted event,
    Emitter<ImportDeckState> emit,
  ) {
    emit(ImportDoneState(event.deck));
  }
}
