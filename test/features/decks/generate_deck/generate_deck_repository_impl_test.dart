import 'dart:io';

import 'package:bahasa/features/decks/generate_deck/data/datasources/ai_deck_json_parser.dart';
import 'package:bahasa/features/decks/generate_deck/data/datasources/local_gemma_deck_generator_datasource.dart';
import 'package:bahasa/features/decks/generate_deck/data/repositories/generate_deck_repository_impl.dart';
import 'package:bahasa/features/decks/generate_deck/domain/entities/deck_generation_request.dart';
import 'package:bahasa/features/decks/import_deck/data/models/euy_deck_model.dart';
import 'package:bahasa/features/login/data/services/model_download_service.dart';
import 'package:bahasa/features/login/domain/entities/ai_model_preference.dart';
import 'package:bahasa/features/settings/domain/entities/app_theme_mode.dart';
import 'package:bahasa/features/settings/domain/entities/notification_settings.dart';
import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';
import 'package:bahasa/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSettingsRepository implements SettingsRepository {
  AiModelType aiModelPreference = AiModelType.online;

  @override
  Future<AiModelType> getAiModelPreference() async => aiModelPreference;

  @override
  Future<void> setAiModelPreference(AiModelType mode) async {
    aiModelPreference = mode;
  }

  @override
  Future<bool> isOnboardingCompleted() async => true;

  @override
  Future<void> setOnboardingCompleted(bool completed) async {}

  @override
  Future<AppThemeMode> getThemeMode() async => AppThemeMode.system;

  @override
  Future<void> setThemeMode(AppThemeMode themeMode) async {}

  @override
  Future<NotificationSettings> getNotificationSettings() async =>
      const NotificationSettings(isEnabled: false);

  @override
  Future<void> setNotificationSettings(NotificationSettings settings) async {}
}

class _FakeModelDownloadService extends ModelDownloadService {
  _FakeModelDownloadService() : super.create();

  String? availablePath;

  @override
  Future<String?> getModelPathIfAvailable() async => availablePath;
}

class _LocalGenerator extends LocalGemmaDeckGeneratorDataSource {
  final int count;
  const _LocalGenerator(this.count);

  @override
  Future<EuyDeckModel> generateDeck({
    required DeckGenerationRequest request,
    required String modelPath,
    void Function(int collected, int total)? onProgress,
  }) async => AiDeckJsonParser.buildEuyDeck(
    request: request,
    generatedName: null,
    generatedExplanation: null,
    cards: AiDeckJsonParser.parseCards([
      for (var i = 0; i < count; i++)
        {'defaultLanguage': 'kata-$i', 'translation': 'word-$i'},
    ]),
  );
}

void main() {
  group('GenerateDeckRepositoryImpl', () {
    late _FakeSettingsRepository settingsRepo;
    late _FakeModelDownloadService downloadService;
    late Directory tempDir;

    setUp(() async {
      settingsRepo = _FakeSettingsRepository();
      downloadService = _FakeModelDownloadService();
      tempDir = await Directory.systemTemp.createTemp('gen_deck_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'skipped AI cannot create a deck or consume an online request',
      () async {
        settingsRepo.aiModelPreference = AiModelType.disabled;
        final repo = GenerateDeckRepositoryImpl(
          settingsRepository: settingsRepo,
          downloadService: downloadService,
          overrideStorageDirectory: tempDir,
        );
        final result = await repo.generateDeck(
          const DeckGenerationRequest(
            name: 'Travel',
            targetCards: 7,
            language: 'en',
            difficulty: 'beginner',
            description: '',
          ),
        );
        expect(result.isSuccess, isFalse);
        expect(result.errorMessage, contains('Select an AI model'));
        expect(await tempDir.list().isEmpty, isTrue);
      },
    );

    const request = DeckGenerationRequest(
      name: 'Travel',
      language: 'en',
      difficulty: 'beginner',
      description: '',
      targetCards: 7,
    );

    GenerateDeckRepositoryImpl localRepo(int count) {
      settingsRepo.aiModelPreference = AiModelType.local;
      downloadService.availablePath = 'fixture';
      return GenerateDeckRepositoryImpl(
        settingsRepository: settingsRepo,
        downloadService: downloadService,
        localGemmaDataSource: _LocalGenerator(count),
        overrideStorageDirectory: tempDir,
      );
    }

    test('local generator can save two decks consecutively', () async {
      final repo = localRepo(7);
      for (var i = 0; i < 2; i++) {
        final result = await repo.generateDeck(request);
        expect(result.isSuccess, isTrue);
        expect(result.cardCount, 7);
      }
    });

    test('mismatched local counts never reach SQLite', () async {
      for (final count in [6, 8]) {
        final result = await localRepo(count).generateDeck(request);
        expect(result.isSuccess, isFalse);
        expect(result.issue, AiFailure.incompleteDeck);
        expect(await tempDir.list().isEmpty, isTrue);
      }
    });

    test('fails local generation if local model is not downloaded', () async {
      settingsRepo.aiModelPreference = AiModelType.local;
      downloadService.availablePath = null;

      final repo = GenerateDeckRepositoryImpl(
        settingsRepository: settingsRepo,
        downloadService: downloadService,
        overrideStorageDirectory: tempDir,
      );

      final result = await repo.generateDeck(
        const DeckGenerationRequest(
          name: 'Local Vocab',
          targetCards: 7,
          language: 'Japanese',
          difficulty: 'beginner',
          description: 'Basic words',
        ),
      );

      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, contains('Local AI model is not ready'));
    });
  });
}
