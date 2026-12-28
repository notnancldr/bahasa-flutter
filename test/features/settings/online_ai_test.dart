import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bahasa/features/settings/data/datasources/ai_key_store.dart';
import 'package:bahasa/features/settings/data/datasources/data_storage_local_data_source.dart';
import 'package:bahasa/features/settings/data/datasources/online_ai_client.dart';
import 'package:bahasa/features/settings/data/datasources/profile_local_data_source.dart';
import 'package:bahasa/features/settings/data/models/user_profile_model.dart';
import 'package:bahasa/features/settings/data/repositories/data_storage_repository_impl.dart';
import 'package:bahasa/features/settings/data/repositories/online_ai_repository_impl.dart';
import 'package:bahasa/features/settings/data/repositories/profile_repository_impl.dart';
import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';
import 'package:bahasa/features/settings/settings_dependencies.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response ok(Object value) =>
    http.Response.bytes(utf8.encode(jsonEncode(value)), 200);
const groq = AiProvider.groq;
const example = 'gsk_fixture';
const rows = {
  'data': [
    {'id': 'new-chat', 'max_completion_tokens': 8192},
  ],
};

class _BrokenStore extends AiKeyStore {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String data, List<String> providers) async =>
      throw Exception(data);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('provider hints are local, ambiguous keys stay manual, conflicts never leave device', () async {
    expect(AiProvider.suggest('sk-example'), isNull);
    expect(AiProvider.suggest('manual'), isNull);
    expect(AiProvider.suggest(' AQ.fixture '), AiProvider.gemini);
    for (final p in AiProvider.values) {
      expect(AiProvider.suggest('${p.prefix}fixture'), p);
    }
    var created = false;
    final client = OnlineAiClient(
      createClient: () {
        created = true;
        throw StateError('network');
      },
    );
    for (final key in [
      'AIzaFixture',
      'sk-or-v1-fixture',
      'sk-ant-api-fixture',
      'gsk_x\ninvalid',
    ]) {
      await expectLater(
        client.catalog(groq, key, Object()),
        throwsA(AiFailure.invalidKey),
      );
    }
    expect(created, isFalse);
  });

  for (final p in AiProvider.values) {
    test(
      '${p.label} catalog, pagination, headers and generation contract',
      () async {
        final key = '${p.prefix}fixture';
        final calls = <http.Request>[];
        const output = '{"cards":[]}';
        final client = OnlineAiClient(
          createClient: () => MockClient((req) async {
            calls.add(req);
            if (req.method == 'POST') {
              return ok(switch (p) {
                AiProvider.claude => {
                  'content': [
                    {'type': 'thinking', 'text': 'private'},
                    {'type': 'text', 'text': output},
                  ],
                },
                AiProvider.gemini => {
                  'candidates': [
                    {
                      'content': {
                        'parts': [
                          {'thought': true, 'text': 'private'},
                          {'text': output},
                        ],
                      },
                    },
                  ],
                },
                _ => {
                  'choices': [
                    {
                      'message': {'content': output},
                    },
                  ],
                },
              });
            }
            return ok(switch (p) {
              AiProvider.gemini => {
                'models': [
                  {
                    'name': 'models/new-chat',
                    'supportedGenerationMethods': ['generateContent'],
                    'outputTokenLimit': 4096,
                  },
                  {
                    'name': 'models/other',
                    'supportedGenerationMethods': ['embedContent'],
                  },
                  {
                    'name': 'models/../bad',
                    'supportedGenerationMethods': ['generateContent'],
                  },
                  {
                    'name': 'models/models/repeated',
                    'supportedGenerationMethods': ['generateContent'],
                  },
                ],
                if (calls.length == 1) 'nextPageToken': 'next+page',
              },
              AiProvider.claude => {
                'data': [
                  {
                    'id': 'new-chat',
                    'max_tokens': 4096,
                    'capabilities': {
                      'structured_outputs': {'supported': true},
                    },
                  },
                ],
                'has_more': calls.length == 1,
                'last_id': 'cursor',
              },
              AiProvider.groq => rows,
              AiProvider.openRouter => {
                'data': [
                  {
                    'id': 'lab/new-chat:variant',
                    'supported_parameters': ['response_format'],
                    'architecture': {
                      'output_modalities': ['text'],
                    },
                    'top_provider': {'max_completion_tokens': 4096},
                  },
                ],
              },
            });
          }),
        );
        final catalog = await client.catalog(p, key, Object());
        expect(catalog.models, hasLength(1));
        final model = catalog.recommend()!;
        expect(
          model.id,
          p == AiProvider.openRouter ? 'lab/new-chat:variant' : 'new-chat',
        );
        expect(await client.generate(p, key, model, 'hello', Object()), output);
        final (host, getPath, postPath, header) = switch (p) {
          AiProvider.groq => (
            'api.groq.com',
            '/openai/v1/models',
            '/openai/v1/chat/completions',
            'authorization',
          ),
          AiProvider.gemini => (
            'generativelanguage.googleapis.com',
            '/v1beta/models',
            '/v1beta/models/new-chat:generateContent',
            'x-goog-api-key',
          ),
          AiProvider.claude => (
            'api.anthropic.com',
            '/v1/models',
            '/v1/messages',
            'x-api-key',
          ),
          AiProvider.openRouter => (
            'openrouter.ai',
            '/api/v1/models/user',
            '/api/v1/chat/completions',
            'authorization',
          ),
        };
        expect(calls.first.url.path, getPath);
        expect(calls.last.url.path, postPath);
        for (final req in calls) {
          expect(req.url.host, host);
          expect(req.url.scheme, 'https');
          expect(req.followRedirects, isFalse);
          expect(req.url.toString(), isNot(contains(key)));
          expect(req.body, isNot(contains(key)));
          expect(
            req.headers[header],
            header == 'authorization' ? 'Bearer $key' : key,
          );
          if (p == AiProvider.claude) {
            expect(req.headers['anthropic-version'], '2023-06-01');
          }
        }
        if (p == AiProvider.gemini) {
          expect(calls[1].url.queryParameters, {'pageToken': 'next+page'});
        }
        if (p == AiProvider.claude) {
          expect(calls[1].url.queryParameters, {'after_id': 'cursor'});
        }
        final body = jsonDecode(calls.last.body);
        expect(calls.last.body, contains('hello'));
        if (p == AiProvider.gemini) {
          expect(
            body['generationConfig']['responseMimeType'],
            'application/json',
          );
        } else {
          expect(body['model'], model.id);
        }
        if (p == AiProvider.openRouter) {
          expect(body['response_format']['type'], 'json_object');
        }
      },
    );
  }

  test('inactive, moderation, embedding and audio excluded, missing capabilities require a choice', () async {
    final client = OnlineAiClient(
      createClient: () => MockClient(
        (_) async => ok({
          'data': [
            {'id': 'inactive', 'active': false},
            {'id': 'moderation-only'},
            {'id': 'lab/embedding'},
            {
              'id': 'audio',
              'output_modalities': ['audio'],
            },
            {'id': 'unknown'},
          ],
        }),
      ),
    );
    final result = await client.catalog(groq, example, Object());
    expect(result.models.single.id, 'unknown');
    expect(result.recommend(), isNull);
    expect(
      AiCatalog(const [
        AiModel('b', text: true, json: true, limit: 5000),
        AiModel('a', text: true, json: true, limit: 5000),
        AiModel('c', text: true, limit: 5000),
      ]).recommend()!.id,
      'a',
    );
    expect(const AiModel('small', limit: 2000).cardsPerChunk, 10);
  });

  test('repeated cursors stop and mark catalog incomplete', () async {
    var calls = 0;
    final client = OnlineAiClient(
      createClient: () => MockClient((_) async {
        calls++;
        return ok({...rows, 'has_more': true, 'last_id': 'repeat'});
      }),
    );
    final result = await client.catalog(AiProvider.claude, 'fixture', Object());
    expect(calls, 2);
    expect(result.incomplete, isTrue);
  });

  for (final (status, failure) in [
    (401, AiFailure.invalidKey),
    (403, AiFailure.permission),
    (429, AiFailure.rateLimited),
    (500, AiFailure.service),
    (302, AiFailure.service),
    (200, AiFailure.empty),
  ]) {
    test('$status is sanitized and never retried', () async {
      var calls = 0;
      final client = OnlineAiClient(
        createClient: () => MockClient((req) async {
          calls++;
          return http.Response(
            status == 200 ? '{"data":[]}' : example,
            status,
            headers: {
              'location': 'https://example.invalid',
              'retry-after': '120',
            },
          );
        }),
      );
      await expectLater(
        client.catalog(groq, example, Object()),
        throwsA(failure),
      );
      if (status == 429) {
        await expectLater(
          client.catalog(groq, example, Object()),
          throwsA(AiFailure.rateLimited),
        );
      }
      expect(calls, 1);
    });
  }

  test('offline and timeout errors do not include raw exceptions', () async {
    final client = OnlineAiClient(
      createClient: () =>
          MockClient((_) async => throw http.ClientException(example)),
    );
    await expectLater(
      client.catalog(groq, example, Object()),
      throwsA(AiFailure.offline),
    );
    final timeout = OnlineAiClient(
      catalogTimeout: Duration.zero,
      createClient: () => MockClient((_) => Completer<http.Response>().future),
    );
    await expectLater(
      timeout.catalog(groq, example, Object()),
      throwsA(AiFailure.timeout),
    );
  });

  test('rotate only on save, session default, secure restore, refresh, expiration and reset', () async {
    var calls = 0;
    var now = DateTime(2026);
    final client = OnlineAiClient(
      createClient: () => MockClient((req) async {
        if (req.headers['authorization'] == 'Bearer gsk_bad') {
          return http.Response(example, 401);
        }
        calls++;
        return ok({
          'data': [
            {'id': 'model'},
            if (calls > 1) {'id': 'new-chat'},
          ],
        });
      }),
    );
    final repo = OnlineAiRepositoryImpl(client: client, now: () => now);
    final initial = await repo.inspect(groq, key: example);
    await repo.save(initial.models.first, remember: false);
    expect(await AiKeyStore().read(), isNull);
    final old = repo.active!;
    await expectLater(
      repo.inspect(groq, key: 'gsk_bad'),
      throwsA(AiFailure.invalidKey),
    );
    expect(repo.active, old);
    expect((await repo.inspect(groq)).models, hasLength(1));
    expect(calls, 1);
    expect((await repo.inspect(groq, refresh: true)).models, hasLength(2));
    now = now.add(const Duration(minutes: 15));
    await repo.inspect(groq);
    expect(calls, 3);
    final next = await repo.inspect(groq, key: 'gsk_replacement');
    expect(repo.active, old);
    await repo.save(next.find('new-chat')!, remember: true);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().map(prefs.get).join(), isNot(contains('gsk_')));
    expect(await AiKeyStore().read(), contains('gsk_replacement'));
    final restored = OnlineAiRepositoryImpl(client: client);
    await restored.initialize();
    expect(restored.active!.model.id, 'new-chat');
    expect(restored.connections.single.remember, isTrue);
    await restored.disconnect(restored.active!.id);
    expect(restored.active, isNull);
    expect(await AiKeyStore().read(), isNull);
    final catalog = await restored.inspect(groq, key: example);
    await restored.save(catalog.models.first, remember: true);
    await restored.reset();
    expect(restored.connections, isEmpty);
    expect(await AiKeyStore().read(), isNull);
  });

  test('secure write failure can be retried in memory', () async {
    final repo = OnlineAiRepositoryImpl(
      store: _BrokenStore(),
      client: OnlineAiClient(
        createClient: () => MockClient((_) async => ok(rows)),
      ),
    );
    final catalog = await repo.inspect(groq, key: example);
    await expectLater(
      repo.save(catalog.models.single, remember: true),
      throwsA(AiFailure.storage),
    );
    expect(repo.active, isNull);
    await repo.save(catalog.models.single, remember: false);
    expect(repo.active!.remember, isFalse);
  });

  test(
    'keeps several same-provider keys with stable primary and backup order',
    () async {
      final repo = OnlineAiRepositoryImpl(
        client: OnlineAiClient(
          createClient: () => MockClient(
            (_) async => ok({
              'data': [
                {'id': 'alpha', 'max_completion_tokens': 8192},
                {'id': 'beta', 'max_completion_tokens': 8192},
                {'id': 'gamma', 'max_completion_tokens': 8192},
              ],
            }),
          ),
        ),
      );

      Future<AiModel> addConnection(
        String key,
        String modelId,
        String label, {
        required bool makePrimary,
      }) async {
        final catalog = await repo.inspect(groq, key: key);
        final model = catalog.find(modelId)!;
        await repo.save(
          model,
          remember: true,
          label: label,
          makePrimary: makePrimary,
        );
        return model;
      }

      await addConnection('gsk_one', 'alpha', 'Main', makePrimary: true);
      final primaryId = repo.active!.id;
      await addConnection('gsk_two', 'beta', 'Backup two', makePrimary: false);
      final secondId = repo.active!.id;
      await addConnection(
        'gsk_three',
        'gamma',
        'Backup three',
        makePrimary: false,
      );
      final thirdId = repo.active!.id;

      await repo.reorder([primaryId, thirdId, secondId]);
      expect(repo.connections.map((c) => c.label), [
        'Main',
        'Backup three',
        'Backup two',
      ]);
      expect(repo.primary!.id, primaryId);
      expect(repo.connections.map((c) => c.provider).toSet(), {groq});
      expect(repo.connections.map((c) => c.id).toSet().length, 3);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().map(prefs.get).join(), isNot(contains('gsk_')));
      final restored = OnlineAiRepositoryImpl(
        client: OnlineAiClient(
          createClient: () => MockClient((_) async => ok(rows)),
        ),
      );
      await restored.initialize();
      expect(restored.connections.map((c) => c.label), [
        'Main',
        'Backup three',
        'Backup two',
      ]);
      expect(restored.primary!.id, primaryId);
      await restored.setPrimary(secondId);
      expect(restored.primary!.id, secondId);
      await restored.disconnect(thirdId);
      expect(restored.connections, hasLength(2));
    },
  );

  test(
    'auto fallback tries a different model on the same connection',
    () async {
      final requestedModels = <String>[];
      final repo = OnlineAiRepositoryImpl(
        client: OnlineAiClient(
          createClient: () => MockClient((req) async {
            if (req.method == 'GET') {
              return ok({
                'data': [
                  {'id': 'alpha', 'max_completion_tokens': 8192},
                  {'id': 'beta', 'max_completion_tokens': 8192},
                ],
              });
            }
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            final model = body['model'] as String;
            requestedModels.add(model);
            if (model == 'alpha') return http.Response('temporary', 500);
            return ok({
              'choices': [
                {
                  'message': {'content': '{"ok":true}'},
                },
              ],
            });
          }),
        ),
      );
      final catalog = await repo.inspect(groq, key: example);
      await repo.save(catalog.find('alpha')!, remember: false);
      await repo.setAutoFallbackEnabled(true);
      final attempted = <String>[];
      final value = await repo.run(repo.active!, (executeChunk, _) async {
        return executeChunk<Map<String, dynamic>>(
          'fixture prompt',
          (text) => jsonDecode(text) as Map<String, dynamic>,
          autoFallback: repo.autoFallbackEnabled,
          onAttempt: (modelId) async => attempted.add(modelId),
        );
      });

      expect(value, {'ok': true});
      expect(requestedModels, ['alpha', 'beta']);
      expect(attempted, ['alpha', 'beta']);
      expect(repo.active!.model.id, 'alpha');
    },
  );

  test('stale catalog cannot overwrite new key or save its model', () async {
    final started = Completer<void>();
    final delayed = Completer<http.Response>();
    final repo = OnlineAiRepositoryImpl(
      client: OnlineAiClient(
        createClient: () => MockClient((req) async {
          if (req.headers['authorization'] == 'Bearer gsk_old') {
            started.complete();
            return delayed.future;
          }
          return ok(rows);
        }),
      ),
    );
    final old = repo.inspect(groq, key: 'gsk_old');
    await started.future;
    final next = await repo.inspect(groq, key: 'gsk_new');
    delayed.complete(
      ok({
        'data': [
          {'id': 'old'},
        ],
      }),
    );
    await expectLater(old, throwsA(AiFailure.cancelled));
    await repo.save(next.models.single, remember: false);
    expect(repo.active!.model.id, 'new-chat');
  });

  test('disabled platforms never create a client or open the vault', () async {
    final repo = OnlineAiRepositoryImpl(enabled: false);
    await repo.initialize();
    await expectLater(
      repo.inspect(groq, key: example),
      throwsA(AiFailure.setup),
    );
    expect(repo.active, isNull);
  });

  test('profile and data deletion remove persisted keys after identity verification', () async {
    final directory = await Directory.systemTemp.createTemp('basa_reset_');
    addTearDown(() => directory.delete(recursive: true));
    final profile = ProfileLocalDataSourceImpl();
    await profile.saveProfile(
      const UserProfileModel(username: 'fixture', defaultLanguage: 'id'),
    );
    final data = DataStorageLocalDataSourceImpl(
      appDocsDirProvider: () async => directory,
    );
    final storage = DataStorageRepositoryImpl(
      dataStorageDataSource: data,
      profileDataSource: profile,
    );
    final profiles = ProfileRepositoryImpl(
      dataStorageDataSource: data,
      profileDataSource: profile,
    );
    final store = AiKeyStore();
    await store.write(
      jsonEncode({
        'active': 'groq',
        'accounts': [
          {'key': example, 'provider': 'groq', 'id': 'test', 'json': false},
        ],
      }),
      ['groq'],
    );
    final shared = SettingsDependencies.onlineAi;
    await shared.initialize();
    expect(shared.active!.provider, groq);
    await expectLater(
      storage.deleteAppData(verificationUsername: 'wrong'),
      throwsA(anything),
    );
    expect(shared.active, isNotNull);
    await storage.deleteAppData(verificationUsername: 'fixture');
    expect(shared.active, isNull);
    expect(await store.read(), isNull);
    await store.write('test value', ['groq']);
    await profiles.deleteProfileAndData();
    expect(await profile.hasProfile(), isFalse);
    expect(await store.read(), isNull);
  });

  test(
    'provider echoes, malformed catalogs and oversized responses are rejected',
    () async {
      for (final body in [
        '{"data":[{"id":"gsk_fixture"}]}',
        '{"error":"unavailable"}',
        'a' * (6 * 1024 * 1024 + 1),
      ]) {
        final client = OnlineAiClient(
          createClient: () => MockClient((_) async => http.Response(body, 200)),
        );
        await expectLater(
          client.catalog(groq, example, Object()),
          throwsA(AiFailure.service),
        );
      }
    },
  );
}
