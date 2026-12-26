import 'package:bahasa/features/settings/domain/repositories/profile_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// State holding the currently active app locale.
class LanguageState {
  final Locale locale;

  const LanguageState(this.locale);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LanguageState &&
          runtimeType == other.runtimeType &&
          locale == other.locale;

  @override
  int get hashCode => locale.hashCode;
}

class LocaleCubit extends Cubit<LanguageState> {
  static const _prefsKey = 'app_language';
  static const _defaultLanguageCode = 'id';
  final ProfileRepository? _profileRepository;

  static Locale get _deviceLocale {
    final language =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return Locale(language == 'en' ? 'en' : _defaultLanguageCode);
  }

  LocaleCubit([this._profileRepository]) : super(LanguageState(_deviceLocale)) {
    _loadSavedLanguage();
  }

  Future<void> _loadSavedLanguage() async {
    String? savedLanguage;

    if (_profileRepository != null) {
      try {
        if (await _profileRepository.hasProfile()) {
          final profile = await _profileRepository.getProfile();
          if (profile.defaultLanguage.isNotEmpty) {
            savedLanguage = profile.defaultLanguage;
          }
        }
      } catch (_) {
        // Fallback to SharedPreferences if profile is not yet available
      }
    }

    if (savedLanguage == null) {
      final prefs = await SharedPreferences.getInstance();
      savedLanguage = prefs.getString(_prefsKey);
    }

    if (!isClosed &&
        savedLanguage != null &&
        savedLanguage != state.locale.languageCode) {
      emit(LanguageState(Locale(savedLanguage)));
    }
  }

  /// Apply the choice immediately without writing a profile during sign-up.
  void previewLanguage(String language) =>
      emit(LanguageState(Locale(language)));

  /// Persists [language] and applies it as the active app locale immediately.
  Future<void> changeLanguage(String language) async {
    if (language == state.locale.languageCode) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, language);

    if (_profileRepository != null) {
      try {
        await _profileRepository.updateDefaultLanguage(language);
      } catch (_) {
        // Ignore failure if profile is not created yet (e.g. during onboarding)
      }
    }

    emit(LanguageState(Locale(language)));
  }

  /// Resets to the default locale and clears the saved preference.
  Future<void> resetToDefault() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);

    emit(LanguageState(_deviceLocale));
  }
}
