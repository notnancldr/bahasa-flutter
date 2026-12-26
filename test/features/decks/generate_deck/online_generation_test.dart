import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:bahasa/features/decks/generate_deck/data/repositories/generate_deck_repository_impl.dart';
import 'package:bahasa/features/decks/generate_deck/domain/entities/deck_generation_request.dart';
import 'package:bahasa/features/settings/data/datasources/online_ai_client.dart';
import 'package:bahasa/features/settings/data/repositories/online_ai_repository_impl.dart';
import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';
import 'package:bahasa/features/settings/settings_dependencies.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late OnlineAiRepositoryImpl online;
  late GenerateDeckRepositoryImpl repo;
  late DeckGenerationRequest request;
  late int gets, posts;
  int? failAt, status;
  Completer<http.Response>? pending;
  final settings = SettingsDependencies.createSettingsRepository();

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('byok_');
    gets = posts = 0;
    failAt = status = null;
    pending = null;
    SharedPreferences.setMockInitialValues({
      'app_ai_model_preference': 'online',
      'app_onboarding_completed': true,
    });
    final client = OnlineAiClient(
      createClient: () => MockClient((req) async {
        if (req.method == 'GET') {
          gets++;
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': gets == 1 ? 'first' : 'next',
                  'max_completion_tokens': 8192,
                },
              ],
            }),
            200,
          );
        }
        posts++;
        if (pending != null) return pending!.future;
        if (failAt == posts) return http.Response('sensitive failure', status!);
        final cards = List.generate(
          25,
          (i) => {
            'defaultLanguage': 'kata-$posts-$i',
            'translation': 'word-$i',
          },
        );
        final content = jsonEncode({'name': 'Animals', 'cards': cards});
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': content},
              },
            ],
          }),
          200,
        );
      }),
    );
    online = OnlineAiRepositoryImpl(client: client);
    final catalog = await online.inspect(AiProvider.groq, key: 'gsk_fixture');
    await online.save(catalog.recommend()!, remember: false);
    repo = GenerateDeckRepositoryImpl(
      onlineAi: online,
      settingsRepository: settings,
      overrideStorageDirectory: directory,
    );
    request = DeckGenerationRequest(
      name: 'Animals',
      language: 'en',
      difficulty: 'beginner',
      description: '',
      reviewed: online.active,
    );
  });
  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('real SQLite save, progress and one shared daily allowance across providers', () async {
    final progress = <int>[];
    final result = await repo.generateDeck(
      request,
      onProgress: (n, total) {
        progress.add(n);
        expect(total, 100);
      },
    );
    expect(result.isSuccess, isTrue);
    expect(result.partial, isFalse);
    expect(progress, [0, 25, 50, 75, 100]);
    final db = await const DeckDbLoader().openDeckDatabase(
      result.deckId,
      overrideDirectory: directory,
    );
    try {
      expect(db.select('select count(*) as n from cards').single['n'], 100);
    } finally {
      db.close();
    }
    expect(posts, 4);
    expect(gets, 1);
    final next = await online.inspect(
      AiProvider.openRouter,
      key: 'sk-or-v1-fixture',
    );
    await online.save(next.models.first, remember: false);
    expect(online.connections, hasLength(2));
    final second = await repo.generateDeck(
      DeckGenerationRequest(
        name: 'Other',
        language: 'id',
        difficulty: 'expert',
        description: '',
        reviewed: online.active,
      ),
    );
    expect(second.issue, AiFailure.dailyLimit);
    expect(posts, 4);
  });

  test(
    'stops after partial quota failure and records only saved deck',
    () async {
      failAt = 2;
      status = 429;
      final result = await repo.generateDeck(request);
      expect(result.partial, isTrue);
      expect(result.cardCount, 25);
      expect(result.issue, AiFailure.quota);
      expect(posts, 2);
      expect(await settings.canGenerateOnlineDeckToday(), isFalse);
    },
  );

  for (final code in [401, 403, 429, 500, 404, 200]) {
    test(
      '$code never repeats a paid POST or consumes the allowance on failure',
      () async {
        failAt = 1;
        status = code;
        final result = await repo.generateDeck(request);
        expect(result.isSuccess, isFalse);
        expect(result.errorMessage, isNot(contains('sensitive')));
        expect(posts, 1);
        expect(gets, code == 404 ? 2 : 1);
        expect(await settings.canGenerateOnlineDeckToday(), isTrue);
        if (code == 404) {
          expect(online.active, isNull);
          expect(result.issue, AiFailure.model);
          expect(
            (await online.inspect(AiProvider.groq)).models.single.id,
            'next',
          );
          expect(gets, 2);
        }
      },
    );
  }

  test(
    'missing model requires re-selection, never starts generation',
    () async {
      await online.inspect(AiProvider.groq, refresh: true);
      expect(online.active, isNull);
      expect((await repo.generateDeck(request)).issue, AiFailure.setup);
      expect(posts, 0);
    },
  );

  test('disconnect cancels pending work and prevents a late save', () async {
    pending = Completer<http.Response>();
    final running = repo.generateDeck(request);
    await Future<void>.delayed(Duration.zero);
    expect(posts, 1);
    expect((await repo.generateDeck(request)).issue, AiFailure.busy);
    await online.disconnect(AiProvider.groq);
    pending!.complete(http.Response('late', 500));
    expect((await running).issue, AiFailure.cancelled);
    expect(posts, 1);
    expect(await directory.list().isEmpty, isTrue);
    expect(await settings.canGenerateOnlineDeckToday(), isTrue);
  });
}
