import 'package:bahasa/core/utils/app_notification_service.dart';
import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../domain/usecases/generate_deck_usecase.dart';
import '../../domain/entities/generated_deck_result.dart';
import '../../domain/entities/deck_generation_draft.dart';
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
    on<RestoreGenerationDraftRequested>(_onRestoreDraft);
    on<ResumeGenerationRequested>(_onResume);
    on<SavePartialGenerationRequested>(_onSavePartial);
    on<DiscardGenerationDraftRequested>(_onDiscardDraft);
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

  int _jobId = 0;
  void _onAttempt(Emitter<GenerateDeckState> emit, int jobId, String modelId) {
    final current = state;
    if (!emit.isDone &&
        current is GenerateDeckInProgressState &&
        current.jobId == jobId &&
        current.activeModel != modelId) {
      emit(current.copyWith(activeModel: modelId));
    }
  }

  Future<void> _onSubmit(
    SubmitGenerationRequested event,
    Emitter<GenerateDeckState> emit,
  ) async {
    if (state is! GenerateDeckWizardState) return;
    final wizard = state as GenerateDeckWizardState;

    final request = wizard.toRequest(event.targetCards, event.reviewed);
    if (!request.isValid) return;
    final started = GenerateDeckInProgressState(
      jobId: ++_jobId,
      deckName: wizard.name,
      language: wizard.language,
      isLocalAi: event.reviewed == null,
      totalCards: request.targetCards,
    );
    emit(started);

    await _setWakeLock(true);

    // Initial system notification for progress
    AppNotificationService().showProgressNotification(
      deckName: wizard.name,
      collectedCards: 0,
      totalCards: request.targetCards,
    );

    try {
      final result = await generateDeckUseCase(
        request,
        onModelAttempt: (id) => _onAttempt(emit, started.jobId, id),
        onProgress: (collected, _) {
          if (collected == 0 || emit.isDone) return;
          final current = state;
          if (current is! GenerateDeckInProgressState ||
              current.jobId != started.jobId) {
            return;
          }
          emit(
            current.copyWith(
              collectedCards: collected,
              commit: collected > current.collectedCards
                  ? current.commit + 1
                  : current.commit,
            ),
          );
          AppNotificationService().showProgressNotification(
            deckName: wizard.name,
            collectedCards: collected,
            totalCards: request.targetCards,
          );
        },
      );
      _emitResult(
        result,
        emit,
        deckName: wizard.name,
        connectionId: event.reviewed?.id,
      );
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

  Future<void> _onRestoreDraft(
    RestoreGenerationDraftRequested event,
    Emitter<GenerateDeckState> emit,
  ) async {
    try {
      final draft = await generateDeckUseCase.getDraft();
      if (!emit.isDone) {
        emit(
          draft == null
              ? const GenerateDeckWizardState()
              : GenerateDeckDraftAvailableState(draft),
        );
      }
    } catch (_) {
      if (!emit.isDone) emit(const GenerateDeckWizardState());
    }
  }

  Future<void> _onResume(
    ResumeGenerationRequested event,
    Emitter<GenerateDeckState> emit,
  ) async {
    late final DeckGenerationDraft? draft;
    try {
      draft = await generateDeckUseCase.getDraft();
    } catch (_) {
      emit(
        const GenerateDeckErrorState(
          'Could not read the saved draft.',
          issue: AiFailure.storage,
        ),
      );
      return;
    }
    if (draft == null || draft.id != event.draftId) {
      emit(const GenerateDeckWizardState());
      return;
    }
    final savedDraft = draft;
    final started = GenerateDeckInProgressState(
      jobId: ++_jobId,
      deckName: savedDraft.request.name,
      language: savedDraft.request.language,
      collectedCards: savedDraft.cards.length,
      totalCards: savedDraft.request.targetCards,
      isLocalAi: false,
    );
    emit(started);
    await _setWakeLock(true);
    try {
      final result = await generateDeckUseCase.resumeDraft(
        event.draftId,
        event.reviewed,
        onModelAttempt: (id) => _onAttempt(emit, started.jobId, id),
        onProgress: (collected, _) {
          if (emit.isDone) return;
          final current = state;
          if (current is! GenerateDeckInProgressState ||
              current.jobId != started.jobId) {
            return;
          }
          emit(
            current.copyWith(
              collectedCards: collected,
              commit: collected > current.collectedCards
                  ? current.commit + 1
                  : current.commit,
            ),
          );
          AppNotificationService().showProgressNotification(
            deckName: savedDraft.request.name,
            collectedCards: collected,
            totalCards: savedDraft.request.targetCards,
          );
        },
      );
      _emitResult(
        result,
        emit,
        deckName: savedDraft.request.name,
        connectionId: event.reviewed.id,
      );
    } catch (_) {
      emit(
        GenerateDeckErrorState(
          'Could not resume the saved draft.',
          issue: AiFailure.storage,
          draftId: savedDraft.id,
          readyCardCount: savedDraft.cards.length,
          targetCards: savedDraft.request.targetCards,
          requestUncertain: savedDraft.requestUncertain,
        ),
      );
    } finally {
      await _setWakeLock(false);
    }
  }

  Future<void> _onSavePartial(
    SavePartialGenerationRequested event,
    Emitter<GenerateDeckState> emit,
  ) async {
    emit(
      const GenerateDeckInProgressState(
        deckName: '',
        language: '',
        totalCards: 1,
      ),
    );
    try {
      final result = await generateDeckUseCase.savePartial(event.draftId);
      _emitResult(result, emit, deckName: result.name);
    } catch (_) {
      emit(
        GenerateDeckErrorState(
          'Could not save the partial deck.',
          issue: AiFailure.storage,
          draftId: event.draftId,
        ),
      );
    }
  }

  Future<void> _onDiscardDraft(
    DiscardGenerationDraftRequested event,
    Emitter<GenerateDeckState> emit,
  ) async {
    try {
      await generateDeckUseCase.discardDraft(event.draftId);
      emit(const GenerateDeckWizardState());
    } catch (_) {
      emit(
        GenerateDeckErrorState(
          'Could not remove the saved draft.',
          issue: AiFailure.storage,
          draftId: event.draftId,
        ),
      );
    }
  }

  void _emitResult(
    GeneratedDeckResult result,
    Emitter<GenerateDeckState> emit, {
    required String deckName,
    String? connectionId,
  }) {
    if (result.isSuccess) {
      emit(GenerateDeckSuccessState(result));
      AppNotificationService().showCompletionNotification(
        deckName: result.name.isEmpty ? deckName : result.name,
        totalCards: result.cardCount,
      );
      return;
    }
    final error = result.errorMessage ?? 'Deck generation failed.';
    emit(
      GenerateDeckErrorState(
        error,
        issue: result.issue,
        draftId: result.draftId,
        failedConnectionId: connectionId,
        readyCardCount: result.readyCardCount,
        targetCards: result.targetCards,
        requestPending: result.requestPending,
        requestUncertain: result.requestUncertain,
      ),
    );
    AppNotificationService().showFailureNotification(
      deckName: deckName,
      errorMessage: error,
    );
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
