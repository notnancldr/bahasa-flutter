import 'package:bahasa/features/login/domain/entities/ai_model_preference.dart';
import 'package:bahasa/features/settings/data/models/app_theme_mode_model.dart';
import 'package:bahasa/features/settings/data/models/notification_settings_model.dart';
import 'package:bahasa/features/settings/domain/entities/app_theme_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class SettingsLocalDataSource {
  Future<AppThemeMode> getThemeMode();
  Future<void> saveThemeMode(AppThemeMode themeMode);
  Future<NotificationSettingsModel> getNotificationSettings();
  Future<void> saveNotificationSettings(NotificationSettingsModel settings);
  Future<AiModelType> getAiModelPreference();
  Future<void> saveAiModelPreference(AiModelType mode);
  Future<bool> isOnboardingCompleted();
  Future<void> saveOnboardingCompleted(bool completed);
}

class SettingsLocalDataSourceImpl implements SettingsLocalDataSource {
  static const _themeKey = 'app_theme_mode';
  static const _notificationsKey = 'app_notifications_enabled';
  static const _aiModelKey = 'app_ai_model_preference';
  static const _onboardingKey = 'app_onboarding_completed';

  final SharedPreferences? _prefs;

  SettingsLocalDataSourceImpl([this._prefs]);

  Future<SharedPreferences> _getPrefs() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    // Remove the old plaintext developer key and the obsolete daily counter.
    for (final legacyKey in const [
      'app_gemini_api_key',
      'app_last_online_deck_date',
    ]) {
      if (prefs.containsKey(legacyKey)) await prefs.remove(legacyKey);
    }
    return prefs;
  }

  @override
  Future<AppThemeMode> getThemeMode() async {
    final prefs = await _getPrefs();
    final value = prefs.getString(_themeKey);
    return AppThemeModeModel.fromStorage(value);
  }

  @override
  Future<void> saveThemeMode(AppThemeMode themeMode) async {
    final prefs = await _getPrefs();
    await prefs.setString(_themeKey, AppThemeModeModel.toStorage(themeMode));
  }

  @override
  Future<NotificationSettingsModel> getNotificationSettings() async {
    final prefs = await _getPrefs();
    final isEnabled = prefs.getBool(_notificationsKey) ?? true;
    return NotificationSettingsModel(isEnabled: isEnabled);
  }

  @override
  Future<void> saveNotificationSettings(
    NotificationSettingsModel settings,
  ) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_notificationsKey, settings.isEnabled);
  }

  @override
  Future<AiModelType> getAiModelPreference() async {
    final prefs = await _getPrefs();
    final val = prefs.getString(_aiModelKey);
    return AiModelType.fromStorage(val);
  }

  @override
  Future<void> saveAiModelPreference(AiModelType mode) async {
    final prefs = await _getPrefs();
    await prefs.setString(_aiModelKey, mode.toStorage());
  }

  @override
  Future<bool> isOnboardingCompleted() async {
    final prefs = await _getPrefs();
    return prefs.getBool(_onboardingKey) ?? false;
  }

  @override
  Future<void> saveOnboardingCompleted(bool completed) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_onboardingKey, completed);
  }
}
