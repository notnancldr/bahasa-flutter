import 'package:bahasa/core/utils/app_notification_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../domain/usecases/generate_deck_usecase.dart';
import 'generate_deck_event.dart';
import 'generate_deck_state.dart';

/// BLoC orchestrating the 4-step wizard, review summary, and generation lifecycle.
class GenerateDeckBloc extends Bloc<GenerateDeckEvent, GenerateDeckState> {
  final GenerateDeckUseCase generateDeckUseCase;

  GenerateDeckBloc({required this.generateDeckUseCase})
    : super(const GenerateDeckWizardState()) {
    on<DeckNameChanged>(_onNameChanged);
    on<DeckCountryChanged>(_onCountryChanged);
    on<DeckDifficultyChanged>(_onDifficultyChanged);
    on<DeckDescriptionChanged>(_onDescriptionChanged);
    on<NextStepRequested>(_onNextStep);
    on<PreviousStepRequested>(_onPreviousStep);
    on<JumpToStepRequested>(_onJumpToStep);
    on<SubmitGenerationRequested>(_onSubmit);
    on<ConfirmGenerationCompleted>(_onConfirmCompleted);
  }

  void _onNameChanged(DeckNameChanged event, Emitter<GenerateDeckState> emit) {
    if (state is GenerateDeckWizardState) {
      emit((state as GenerateDeckWizardState).copyWith(name: event.name));
    }
  }

  void _onCountryChanged(
    DeckCountryChanged event,
    Emitter<GenerateDeckState> emit,
  ) {
    if (state is GenerateDeckWizardState) {
      emit(
        (state as GenerateDeckWizardState).copyWith(
          language: event.languageCode,
        ),
      );
    }
  }

  void _onDifficultyChanged(
    DeckDifficultyChanged event,
    Emitter<GenerateDeckState> emit,
  ) {
    if (state is GenerateDeckWizardState) {
      emit(
        (state as GenerateDeckWizardState).copyWith(
          difficulty: event.difficulty,
        ),
      );
    }
  }

  void _onDescriptionChanged(
    DeckDescriptionChanged event,
    Emitter<GenerateDeckState> emit,
  ) {
    if (state is GenerateDeckWizardState) {
      emit(
        (state as GenerateDeckWizardState).copyWith(
          description: event.description,
        ),
      );
    }
  }

  void _onNextStep(NextStepRequested event, Emitter<GenerateDeckState> emit) {
    if (state is GenerateDeckWizardState) {
      final current = state as GenerateDeckWizardState;
      if (current.step < 4) {
        emit(current.copyWith(step: current.step + 1));
      }
    }
  }

  void _onPreviousStep(
    PreviousStepRequested event,
    Emitter<GenerateDeckState> emit,
  ) {
    if (state is GenerateDeckWizardState) {
      final current = state as GenerateDeckWizardState;
      if (current.step > 0) {
        emit(current.copyWith(step: current.step - 1));
      }
    }
  }

  void _onJumpToStep(
    JumpToStepRequested event,
    Emitter<GenerateDeckState> emit,
  ) {
    if (state is GenerateDeckWizardState) {
      emit((state as GenerateDeckWizardState).copyWith(step: event.stepIndex));
    }
  }

  Future<void> _onSubmit(
    SubmitGenerationRequested event,
    Emitter<GenerateDeckState> emit,
  ) async {
    if (state is! GenerateDeckWizardState) return;
    final wizard = state as GenerateDeckWizardState;

    final request = wizard.toRequest(event.reviewed);
    final local = event.reviewed == null;
    emit(
      GenerateDeckInProgressState(
        deckName: wizard.name,
        language: wizard.language,
        collectedCards: 0,
        isLocalAi: local,
        totalCards: local ? 50 : 100,
      ),
    );

    await _setWakeLock(true);

    // Initial system notification for progress
    AppNotificationService().showProgressNotification(
      deckName: wizard.name,
      collectedCards: 0,
      totalCards: local ? 50 : 100,
    );

    try {
      final result = await generateDeckUseCase(
        request,
        onProgress: (collected, total) {
          if (!emit.isDone) {
            emit(
              GenerateDeckInProgressState(
                deckName: wizard.name,
                language: wizard.language,
                collectedCards: collected,
                totalCards: total,
                isLocalAi: local,
              ),
            );
          }
          AppNotificationService().showProgressNotification(
            deckName: wizard.name,
            collectedCards: collected,
            totalCards: total,
          );
        },
      );
      if (result.isSuccess) {
        emit(GenerateDeckSuccessState(result));
        AppNotificationService().showCompletionNotification(
          deckName: wizard.name,
          totalCards: result.cardCount,
        );
      } else {
        emit(
          GenerateDeckErrorState(
            result.errorMessage ?? 'Deck generation failed.',
            result.issue,
          ),
        );
        AppNotificationService().showFailureNotification(
          deckName: wizard.name,
          errorMessage: result.errorMessage ?? 'Deck generation failed.',
        );
      }
    } catch (_) {
      const message = 'Deck generation failed.';
      emit(GenerateDeckErrorState(message));
      AppNotificationService().showFailureNotification(
        deckName: wizard.name,
        errorMessage: message,
      );
    } finally {
      await _setWakeLock(false);
    }
  }

  Future<void> _setWakeLock(bool enabled) async {
    try {
      await WakelockPlus.toggle(enable: enabled);
    } catch (error) {
      debugPrint('Wake lock unavailable (${error.runtimeType}).');
    }
  }

  void _onConfirmCompleted(
    ConfirmGenerationCompleted event,
    Emitter<GenerateDeckState> emit,
  ) {
    if (state is GenerateDeckInProgressState) return;
    emit(const GenerateDeckWizardState());
  }
}
