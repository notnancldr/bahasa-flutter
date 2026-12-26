import 'package:bahasa/core/localization/locale_cubit.dart';
import 'package:bahasa/features/login/domain/enums/login_step_enum.dart';
import 'package:bahasa/features/login/domain/usecases/login_usecases.dart';
import 'package:bahasa/features/login/presentation/bloc/login/login_event.dart';
import 'package:bahasa/features/login/presentation/bloc/login/login_state.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final LocaleCubit localeCubit;
  final ValidateLoginInputUseCase _validateLoginInputUseCase;
  final SaveLoginProfileUseCase _saveLoginProfileUseCase;

  LoginBloc({
    required this.localeCubit,
    ValidateLoginInputUseCase? validateLoginInputUseCase,
    SaveLoginProfileUseCase? saveLoginProfileUseCase,
  }) : _validateLoginInputUseCase =
           validateLoginInputUseCase ?? const ValidateLoginInputUseCase(),
       _saveLoginProfileUseCase =
           saveLoginProfileUseCase ?? const SaveLoginProfileUseCase(),
       super(DefaultLoginState()) {
    on<InputUsername>(_handleUsernameInput);
    on<SelectDefaultLanguage>(_handleDefaultLanguage);
    on<SaveProfile>(_handleSaveProfile);
    on<PreviousStep>(_handlePreviousStep);
  }

  bool _validateUsername(
    String? username, {
    int minLength = 3,
    int maxLength = 20,
  }) {
    return _validateLoginInputUseCase.validateUsername(
      username,
      minLength: minLength,
      maxLength: maxLength,
    );
  }

  bool _validateLanguage(String? language) {
    return _validateLoginInputUseCase.validateLanguage(language);
  }

  Future<void> _handleUsernameInput(
    InputUsername event,
    Emitter<LoginState> emit,
  ) async {
    final isValid = _validateUsername(event.username);
    final currentState = state;

    emit(
      currentState is InputState
          ? currentState.copyWith(
              step: LoginStep.username,
              username: event.username,
              isUsernameValid: isValid,
            )
          : DefaultLoginState(),
    );
  }

  void _handleDefaultLanguage(
    SelectDefaultLanguage event,
    Emitter<LoginState> emit,
  ) {
    final currentState = state;
    if (currentState is! InputState || currentState.saving) return;
    final language = event.language ?? localeCubit.state.locale.languageCode;
    if (!_validateLanguage(language)) return;
    emit(
      currentState.copyWith(
        step: LoginStep.language,
        language: language,
        isLanguageValid: true,
        saveFailed: false,
      ),
    );
    localeCubit.previewLanguage(language);
  }

  Future<void> _handleSaveProfile(
    SaveProfile event,
    Emitter<LoginState> emit,
  ) async {
    final currentState = state;
    if (currentState is! InputState || currentState.saving) return;
    emit(currentState.copyWith(saving: true, saveFailed: false));
    try {
      await _saveLoginProfileUseCase(
        username: currentState.username,
        language: currentState.language,
        isUsernameValid: currentState.isUsernameValid,
        isLanguageValid: currentState.isLanguageValid,
      );
      emit(ProfileSavedState());
    } catch (_) {
      emit(currentState.copyWith(saveFailed: true));
    }
  }

  void _handlePreviousStep(LoginEvent event, Emitter<LoginState> emit) {
    final currentState = state;
    if (currentState is! InputState || currentState.saving) return;

    emit(switch (currentState) {
      InputState(step: LoginStep.language) => currentState.copyWith(
        step: LoginStep.username,
        saveFailed: false,
      ),
      InputState(step: LoginStep.username) => currentState,
    });
  }
}
