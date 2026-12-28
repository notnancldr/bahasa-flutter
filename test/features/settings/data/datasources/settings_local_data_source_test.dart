import 'package:bahasa/features/login/domain/entities/ai_model_preference.dart';
import 'package:bahasa/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsLocalDataSourceImpl', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('removes legacy keys without clearing other settings', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_gemini_api_key', 'fixture');
      await prefs.setString('app_last_online_deck_date', '2026-01-01');
      await prefs.setBool('app_onboarding_completed', true);
      final dataSource = SettingsLocalDataSourceImpl(prefs);
      expect(await dataSource.isOnboardingCompleted(), isTrue);
      expect(prefs.containsKey('app_gemini_api_key'), isFalse);
      expect(prefs.containsKey('app_last_online_deck_date'), isFalse);
    });

    test('saves and retrieves aiModelPreference', () async {
      final prefs = await SharedPreferences.getInstance();
      final dataSource = SettingsLocalDataSourceImpl(prefs);

      expect(
        await dataSource.getAiModelPreference(),
        equals(AiModelType.online),
      );

      await dataSource.saveAiModelPreference(AiModelType.local);
      expect(
        await dataSource.getAiModelPreference(),
        equals(AiModelType.local),
      );
    });
  });
}
