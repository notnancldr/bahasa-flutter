import 'package:bahasa/features/login/domain/enums/login_step_enum.dart';
import 'package:flutter/material.dart';

@immutable
sealed class LoginState {}

class InputState extends LoginState {
  final String username;
  final String? language;

  final bool isUsernameValid;
  final bool isLanguageValid;
  final bool saving;
  final bool saveFailed;

  final LoginStep step;

  InputState({
    required this.username,
    required this.language,
    required this.isUsernameValid,
    required this.isLanguageValid,
    this.saving = false,
    this.saveFailed = false,
    required this.step,
  });

  InputState copyWith({
    String? username,
    String? language,
    bool? isUsernameValid,
    bool? isLanguageValid,
    bool? saving,
    bool? saveFailed,
    LoginStep? step,
  }) {
    return InputState(
      username: username ?? this.username,
      language: language ?? this.language,
      isUsernameValid: isUsernameValid ?? this.isUsernameValid,
      isLanguageValid: isLanguageValid ?? this.isLanguageValid,
      saving: saving ?? this.saving,
      saveFailed: saveFailed ?? this.saveFailed,
      step: step ?? this.step,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is InputState &&
        other.username == username &&
        other.language == language &&
        other.isUsernameValid == isUsernameValid &&
        other.isLanguageValid == isLanguageValid &&
        other.saving == saving &&
        other.saveFailed == saveFailed &&
        other.step == step;
  }

  @override
  int get hashCode => Object.hash(
    username,
    language,
    isUsernameValid,
    isLanguageValid,
    step,
    saving,
    saveFailed,
  );
}

class DefaultLoginState extends InputState {
  DefaultLoginState()
    : super(
        username: "",
        isUsernameValid: false,
        language: null,
        isLanguageValid: false,
        step: LoginStep.username,
      );
}

class ProfileSavedState extends LoginState {}
