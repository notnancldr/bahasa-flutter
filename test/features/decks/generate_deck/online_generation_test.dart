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
  late List<String> prompts;
  int? failAt, status;
  int cardsPerResponse = 25;
  Completer<http.Response>? pending;
  final settings = SettingsDependencies.createSettingsRepository();

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('byok_');
    gets = posts = 0;
    prompts = [];
    failAt = status = null;
    cardsPerResponse = 25;
    pending = null;
    SharedPreferences.setMockInitialValues({
      'app_ai_model_preference': 'online',
      'app_onboarding_completed': true,
      'app_last_online_deck_date': DateTime.now()
          .toIso8601String()
          .split('T')
          .first,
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
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        prompts.add(body['messages'][0]['content'] as String);
        if (pending != null) return pending!.future;
        if (failAt == posts) return http.Response('sensitive failure', status!);
        final cards = List.generate(
          cardsPerResponse,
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
      targetCards: 37,
      language: 'en',
      difficulty: 'beginner',
      description: '',
      reviewed: online.active,
    );
  });
  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test(
    'saves exactly 37 cards and allows immediate repeats across providers',
    () async {
      final attempts = <String>[];
      final progress = <int>[];
      final result = await repo.generateDeck(
        request,
        onModelAttempt: attempts.add,
        onProgress: (n, total) {
          progress.add(n);
          expect(total, 37);
        },
      );
      expect(result.isSuccess, isTrue);
      expect(result.cardCount, 37);
      expect(progress, [0, 25, 37]);
      expect(attempts, ['first', 'first']);
      final db = await const DeckDbLoader().openDeckDatabase(
        result.deckId,
        overrideDirectory: directory,
      );
      try {
        expect(db.select('select count(*) as n from cards').single['n'], 37);
      } finally {
        db.close();
      }
      expect(posts, 2);
      expect((await repo.generateDeck(request)).isSuccess, isTrue);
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
          targetCards: 1,
          language: 'id',
          difficulty: 'expert',
          description: '',
          reviewed: online.active,
        ),
      );
      expect(second.isSuccess, isTrue);
      expect(second.cardCount, 1);
      expect(posts, 5);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('app_last_online_deck_date'), isFalse);
    },
  );

  test(
    'short responses fill the remaining cards within the disclosed budget',
    () async {
      cardsPerResponse = 15;
      final result = await repo.generateDeck(request);
      expect(result.cardCount, 37);
      expect(posts, 3);
    },
  );

  test(
    'exhausting the request budget does not write an incomplete deck',
    () async {
      cardsPerResponse = 8;
      final result = await repo.generateDeck(request);
      expect(result.isSuccess, isFalse);
      expect(result.issue, AiFailure.incompleteDeck);
      expect(posts, 4);
      expect(posts, request.maxRequests);
      expect(await directory.list().isEmpty, isFalse);
    },
  );

  test('stops early when one more chunk cannot cover the gap', () async {
    cardsPerResponse = 1;
    final result = await repo.generateDeck(request);
    expect(result.issue, AiFailure.incompleteDeck);
    // Three cards collected. The last request can only ask for 25 of the 34 missing.
    expect(posts, 3);
    expect(await directory.list().isEmpty, isFalse);
  });

  test(
    'provider quota failure stops immediately and leaves no partial deck',
    () async {
      failAt = 2;
      status = 429;
      final result = await repo.generateDeck(request);
      expect(result.isSuccess, isFalse);
      expect(result.cardCount, 0);
      expect(result.issue, AiFailure.rateLimited);
      expect(posts, 2);
      expect(await directory.list().isEmpty, isFalse);
    },
  );

  test(
    'reports the actual fallback model for each POST and only committed cards',
    () async {
      await online.setAutoFallbackEnabled(true);
      failAt = 1;
      status = 404;
      final attempts = <String>[];
      final committed = <int>[];
      final result = await repo.generateDeck(
        request,
        onModelAttempt: attempts.add,
        onProgress: (n, _) => committed.add(n),
      );
      expect(result.isSuccess, isTrue);
      expect(attempts, ['first', 'next', 'next']);
      expect(posts, attempts.length);
      expect(committed, [0, 25, 37]);
    },
  );

  for (final code in [401, 403, 429, 500, 404, 200]) {
    test('$code never repeats a failed POST or saves a deck', () async {
      failAt = 1;
      status = code;
      final result = await repo.generateDeck(request);
      expect(result.isSuccess, isFalse);
      expect(result.errorMessage, isNot(contains('sensitive')));
      expect(posts, 1);
      expect(gets, 1);
      expect(await directory.list().isEmpty, isFalse);
      if (code == 404) {
        expect(online.active, isNull);
        expect(result.issue, AiFailure.model);
        expect(gets, 1);
      }
    });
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

  test(
    'resumes only remaining cards on another key and keeps chunk draft',
    () async {
      failAt = 2;
      status = 500;
      final failed = await repo.generateDeck(request);
      expect(failed.isSuccess, isFalse);
      expect(failed.readyCardCount, 25);
      expect(failed.draftId, isNotNull);

      final draft = await repo.getDraft();
      expect(draft?.cards, hasLength(25));
      final backupCatalog = await online.inspect(
        AiProvider.groq,
        key: 'gsk_backup',
      );
      await online.save(
        backupCatalog.recommend()!,
        remember: false,
        label: 'Backup key',
        makePrimary: false,
      );
      failAt = null;

      final resumed = await repo.resumeDraft(failed.draftId!, online.active!);
      expect(resumed.isSuccess, isTrue);
      expect(resumed.cardCount, 37);
      expect(posts, 3);
      expect(prompts.last, contains('tepat 12 kosakata'));
      expect(prompts.last, contains('kata-1-0'));
      expect(prompts.last, contains('Dilarang keras menggunakan kata-kata'));
      expect(await repo.getDraft(), isNull);
    },
  );

  test(
    'saves successful cards as a partial deck after generation fails',
    () async {
      failAt = 2;
      status = 500;
      final failed = await repo.generateDeck(request);
      expect(failed.readyCardCount, 25);

      final partial = await repo.savePartial(failed.draftId!);
      expect(partial.isSuccess, isTrue);
      expect(partial.cardCount, 25);
      expect(await repo.getDraft(), isNull);
    },
  );

  test('disconnect cancels pending work and prevents a late save', () async {
    pending = Completer<http.Response>();
    final running = repo.generateDeck(request);
    for (var attempt = 0; attempt < 100 && posts == 0; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(posts, 1);
    expect((await repo.generateDeck(request)).issue, AiFailure.busy);
    await online.disconnect(online.active!.id);
    pending!.complete(http.Response('late', 500));
    expect((await running).issue, AiFailure.cancelled);
    expect(posts, 1);
    expect(await directory.list().isEmpty, isFalse);
  });
}
