import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../domain/repositories/online_ai_repository.dart';

typedef _Json = Map<String, dynamic>;

class OnlineAiClient {
  OnlineAiClient({
    this.createClient = http.Client.new,
    this.now = DateTime.now,
    this.catalogTimeout = const Duration(seconds: 25),
    this.generationTimeout = const Duration(seconds: 90),
  });

  final http.Client Function() createClient;
  final DateTime Function() now;
  final Duration catalogTimeout, generationTimeout;
  final _calls = <Object, http.Client>{};
  final _retryAt = <(AiProvider, String), DateTime>{};

  void cancel(Object token) => _calls.remove(token)?.close();

  Future<AiCatalog> catalog(
    AiProvider provider,
    String key,
    Object token,
  ) => _withClient(provider, key, token, catalogTimeout, (client) async {
    final models = <String, AiModel>{};
    final seen = <String>{};
    final path = provider == AiProvider.openRouter ? '/models/user' : '/models';
    Map<String, String>? query;
    for (var page = 0; page < 20; page++) {
      final data = await _send(client, provider, key, path, query: query);
      final rows = data[provider == AiProvider.gemini ? 'models' : 'data'];
      if (rows is! List) throw AiFailure.service;
      for (final row in rows.whereType<_Json>()) {
        final model = _normalize(provider, row);
        if (model != null) models[model.id] = model;
        if (models.length >= 5000) {
          return AiCatalog(models.values, incomplete: true);
        }
      }
      final cursor = switch (provider) {
        AiProvider.gemini => data['nextPageToken'],
        AiProvider.claude when data['has_more'] == true =>
          data['last_id'] ?? '',
        _ => null,
      };
      if (cursor == null || (provider == AiProvider.gemini && cursor == '')) {
        if (models.isEmpty) throw AiFailure.empty;
        return AiCatalog(models.values);
      }
      if (cursor is! String ||
          cursor.isEmpty ||
          cursor.length > 2048 ||
          !seen.add(cursor) ||
          _calls[token] != client) {
        break;
      }
      query = {
        provider == AiProvider.gemini ? 'pageToken' : 'after_id': cursor,
      };
    }
    if (models.isEmpty) throw AiFailure.service;
    return AiCatalog(models.values, incomplete: true);
  });

  Future<String> generate(
    AiProvider provider,
    String key,
    AiModel model,
    String prompt,
    Object token,
  ) => _withClient(provider, key, token, generationTimeout, (client) async {
    if (!provider.validId(model.id)) throw AiFailure.model;
    final limit = (model.limit ?? 8192).clamp(1, 8192);
    final messages = [
      {'role': 'user', 'content': prompt},
    ];
    final (path, body) = switch (provider) {
      AiProvider.gemini => (
        '/models/${model.id}:generateContent',
        {
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'responseMimeType': 'application/json',
            'maxOutputTokens': limit,
          },
        },
      ),
      AiProvider.claude => (
        '/messages',
        {'model': model.id, 'messages': messages, 'max_tokens': limit},
      ),
      AiProvider.groq || AiProvider.openRouter => (
        '/chat/completions',
        {
          'model': model.id,
          'messages': messages,
          if (provider == AiProvider.groq)
            'max_completion_tokens': limit
          else
            'max_tokens': limit,
          if (model.json) 'response_format': {'type': 'json_object'},
        },
      ),
    };
    final result = await _send(client, provider, key, path, body: body);
    final text = switch (provider) {
      AiProvider.gemini => _textParts(
        result['candidates']?[0]?['content']?['parts'],
        gemini: true,
      ),
      AiProvider.claude => _textParts(result['content']),
      _ => result['choices']?[0]?['message']?['content'],
    };
    if (text is! String || text.trim().isEmpty) throw AiFailure.invalidOutput;
    return text;
  });

  String _textParts(dynamic parts, {bool gemini = false}) {
    if (parts is! List) throw AiFailure.invalidOutput;
    return parts
        .whereType<_Json>()
        .where((x) => gemini ? x['thought'] != true : x['type'] == 'text')
        .map((x) => x['text'])
        .whereType<String>()
        .join();
  }

  Future<T> _withClient<T>(
    AiProvider p,
    String key,
    Object token,
    Duration limit,
    Future<T> Function(http.Client) request,
  ) async {
    if (!p.accepts(key)) throw AiFailure.invalidKey;
    if (_retryAt[(p, key)]?.isAfter(now()) == true) {
      throw AiFailure.rateLimited;
    }
    final client = _calls[token] = createClient();
    try {
      final value = await request(client).timeout(limit);
      if (_calls[token] != client) throw AiFailure.cancelled;
      return value;
    } on AiFailure {
      rethrow;
    } on TimeoutException {
      throw AiFailure.timeout;
    } on http.ClientException {
      throw AiFailure.offline;
    } catch (_) {
      throw AiFailure.service;
    } finally {
      cancel(token);
    }
  }

  Future<_Json> _send(
    http.Client client,
    AiProvider p,
    String key,
    String path, {
    Map<String, String>? query,
    _Json? body,
  }) async {
    final uri = Uri.https(p.host, '${p.base}$path', query);
    final request = http.Request(body == null ? 'GET' : 'POST', uri)
      ..followRedirects = false
      ..headers.addAll(switch (p) {
        AiProvider.gemini => {'x-goog-api-key': key},
        AiProvider.claude => {
          'x-api-key': key,
          'anthropic-version': '2023-06-01',
        },
        _ => {'authorization': 'Bearer $key'},
      });
    if (body != null) {
      request.headers['content-type'] = 'application/json; charset=utf-8';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    }
    final response = await client.send(request);
    final status = response.statusCode;
    if (status == 429 || status == 503) {
      _backoff(p, key, response.headers['retry-after']);
    }
    final buffer = BytesBuilder(copy: false);
    final maxBytes = status != 200
        ? 65536
        : body == null
        ? 6 * 1024 * 1024
        : 512 * 1024;
    await for (final part in response.stream) {
      if (buffer.length + part.length > maxBytes) {
        if (status == 200) throw AiFailure.service;
        break;
      }
      buffer.add(part);
    }
    final raw = utf8.decode(buffer.takeBytes(), allowMalformed: true);
    if (status != 200) {
      if (status == 400 && raw.contains('API_KEY_INVALID')) {
        throw AiFailure.invalidKey;
      }
      if (body != null &&
          (status == 404 ||
              status == 410 ||
              (status == 400 || status == 403) &&
                  RegExp(
                    r'model_(not_found|decommissioned|not_supported|not_allowed)|model.{0,100}(not found|not supported|not available|access denied|does not exist)',
                    caseSensitive: false,
                  ).hasMatch(raw))) {
        throw AiFailure.model;
      }
      throw switch (status) {
        401 => AiFailure.invalidKey,
        403 => AiFailure.permission,
        402 => AiFailure.quota,
        429 => AiFailure.rateLimited,
        408 || 504 => AiFailure.timeout,
        _ => AiFailure.service,
      };
    }
    // Never expose a provider echo of a credential in a label, cursor or deck.
    final dynamic decoded;
    try {
      decoded = jsonDecode(
        raw,
        reviver: (_, value) {
          if (value is String && value.contains(key)) {
            throw AiFailure.service;
          }
          return value;
        },
      );
    } on FormatException {
      if (body != null) throw AiFailure.invalidOutput;
      throw AiFailure.service;
    }
    if (decoded is! _Json) throw AiFailure.service;
    return decoded;
  }

  void _backoff(AiProvider p, String key, String? value) {
    if (value == null) return;
    try {
      final seconds = int.tryParse(value);
      _retryAt[(p, key)] = seconds == null
          ? HttpDate.parse(value)
          : now().add(Duration(seconds: seconds.clamp(0, 86400)));
    } catch (_) {
      // Ignore malformed server dates without logging the header.
    }
  }
}

AiModel? _normalize(AiProvider p, _Json row) {
  final gemini = p == AiProvider.gemini;
  final raw = row[gemini ? 'name' : 'id'];
  if (raw is! String ||
      row['active'] == false ||
      const [
        'disabled',
        'retired',
        'inactive',
        'decommissioned',
      ].contains(row['status']?.toString().toLowerCase())) {
    return null;
  }
  final id = gemini ? raw.replaceFirst(RegExp(r'^models/'), '') : raw;
  if (!p.validId(id)) return null;
  final methods = row['supportedGenerationMethods'];
  if (gemini && (methods is! List || !methods.contains('generateContent'))) {
    return null;
  }
  final outputs =
      row['architecture']?['output_modalities'] ??
      row['output_modalities'] ??
      row['outputModalities'];
  final inputs =
      row['architecture']?['input_modalities'] ?? row['input_modalities'];
  bool hasText(dynamic list) =>
      list is List && list.any((v) => v.toString().toLowerCase() == 'text');
  if (outputs is List && outputs.isNotEmpty && !hasText(outputs) ||
      inputs is List && inputs.isNotEmpty && !hasText(inputs)) {
    return null;
  }
  final task = row['task'] ?? row['type'];
  if (RegExp(
    r'(^|[/_. -])(embedding[s]?|moderation|speech|tts|transcription|rerank|guard|safeguard)([/_. -]|$)',
    caseSensitive: false,
  ).hasMatch('$task $id')) {
    return null;
  }
  if (!hasText(outputs) &&
      RegExp(
        r'(^|[/_. -])(image|audio|music|video|asr)([/_. -]|$)',
        caseSensitive: false,
      ).hasMatch('$task $id')) {
    return null;
  }
  final limit =
      row['outputTokenLimit'] ??
      row['max_completion_tokens'] ??
      row['max_tokens'] ??
      row['top_provider']?['max_completion_tokens'];
  final params = row['supported_parameters'];
  final caps = row['capabilities'];
  final structured = caps is Map ? caps['structured_outputs'] : null;
  final json =
      params is List && params.contains('response_format') ||
      caps is Map &&
          (caps['json_mode'] == true ||
              structured == true ||
              structured is Map && structured['supported'] == true);
  final text =
      hasText(outputs) ||
      json ||
      task == 'chat' ||
      task == 'text-generation' ||
      gemini && limit is int ||
      p == AiProvider.claude && caps is Map ||
      p == AiProvider.groq && row['max_completion_tokens'] is int;
  final label = row['displayName'] ?? row['display_name'] ?? row['name'];
  return AiModel(
    id,
    label: label is String && label != raw && label.length <= 160
        ? label
        : null,
    text: text,
    json: json,
    limit: limit is int && limit > 0 ? limit : null,
  );
}
