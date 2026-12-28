import 'dart:convert';
import 'dart:math';

import '../../domain/repositories/online_ai_repository.dart';
import '../datasources/ai_key_store.dart';
import '../datasources/online_ai_client.dart';

class _Account {
  _Account({
    required this.id,
    required this.provider,
    required this.key,
    required this.label,
    this.model,
    this.remember = false,
    this.order = 0,
  });

  final String id;
  final AiProvider provider;
  final String key;
  String label;
  AiModel? model;
  bool remember;
  int order;
  bool modelUnavailable = false;
  AiCatalog? catalog;
  DateTime? fetched;

  AiConnection connection({required bool isPrimary}) {
    final selected = model;
    if (selected == null) throw StateError('Connection has no model.');
    return AiConnection(
      provider,
      selected,
      remember,
      id: id,
      label: label,
      isPrimary: isPrimary,
      order: order,
      isAvailable: !modelUnavailable,
    );
  }
}

class OnlineAiRepositoryImpl implements OnlineAiRepository {
  OnlineAiRepositoryImpl({
    OnlineAiClient? client,
    AiKeyStore? store,
    this.enabled = true,
    this.now = DateTime.now,
  }) : _client = client ?? OnlineAiClient(),
       _store = store ?? AiKeyStore();

  final bool enabled;
  final DateTime Function() now;
  final OnlineAiClient _client;
  final AiKeyStore _store;
  final _accounts = <String, _Account>{};
  Future<void>? _loading;
  _Account? _draft;
  Object? _lookup, _running;
  String? _primaryId, _activeId;
  bool _saving = false;

  @override
  bool storageUnavailable = false;
  @override
  bool autoFallbackEnabled = false;
  @override
  AiConnection? get active => _connection(_activeId);
  @override
  AiConnection? get primary => _connection(_primaryId);
  @override
  AiConnection? get inspectedConnection => _draft?.model == null
      ? null
      : _draft!.connection(isPrimary: _draft!.id == _primaryId);
  @override
  Iterable<AiConnection> get connections => List.unmodifiable(
    _sortedAccounts()
        .where((a) => a.model != null)
        .map((a) => a.connection(isPrimary: a.id == _primaryId)),
  );

  AiConnection? _connection(String? id) {
    if (id == null) return null;
    final account = _accounts[id];
    return account?.model == null
        ? null
        : account!.connection(isPrimary: id == _primaryId);
  }

  List<_Account> _sortedAccounts() => _accounts.values.toList()
    ..sort((a, b) {
      if (a.id == _primaryId) return -1;
      if (b.id == _primaryId) return 1;
      final order = a.order.compareTo(b.order);
      return order == 0 ? a.id.compareTo(b.id) : order;
    });

  @override
  Future<void> initialize() => _loading ??= _restore();

  Future<void> _restore() async {
    if (!enabled) return;
    autoFallbackEnabled = await _store.readAutoFallback();
    try {
      final data = await _store.read();
      if (data == null) return;
      final snapshot = jsonDecode(data);
      if (snapshot is! Map) throw AiFailure.storage;
      if (snapshot['version'] == 2) {
        _restoreV2(snapshot);
      } else {
        _restoreV1(snapshot);
        await _persist(_accounts, _primaryId);
      }
      _activeId = _primaryId;
    } catch (_) {
      storageUnavailable = true;
      _accounts.clear();
      _primaryId = _activeId = null;
    }
  }

  void _restoreV2(Map snapshot) {
    final rawAccounts = snapshot['accounts'];
    if (rawAccounts is! List || rawAccounts.length > 32) {
      throw AiFailure.storage;
    }
    final restored = <String, _Account>{};
    for (final row in rawAccounts) {
      if (row is! Map) throw AiFailure.storage;
      final id = row['id'];
      final providerName = row['provider'];
      final key = row['key'];
      final label = row['label'];
      final modelId = row['modelId'];
      if (id is! String ||
          !_validId(id) ||
          providerName is! String ||
          key is! String ||
          label is! String ||
          modelId is! String) {
        throw AiFailure.storage;
      }
      final provider = AiProvider.values.byName(providerName);
      final model = AiModel(
        modelId,
        json: row['json'] == true,
        limit: row['limit'] is int ? row['limit'] as int : null,
      );
      if (!provider.accepts(key) ||
          !provider.validId(model.id) ||
          !_validLabel(label) ||
          restored.containsKey(id)) {
        throw AiFailure.storage;
      }
      restored[id] = _Account(
        id: id,
        provider: provider,
        key: key,
        label: label,
        model: model,
        remember: true,
        order: row['order'] is int ? row['order'] as int : restored.length,
      );
    }
    final primary = snapshot['primaryId'];
    if (primary != null &&
        (primary is! String || !restored.containsKey(primary))) {
      throw AiFailure.storage;
    }
    _accounts.addAll(restored);
    _primaryId = primary as String?;
    if (_primaryId == null && restored.isNotEmpty) {
      _primaryId = _sortedAccounts().first.id;
    }
  }

  void _restoreV1(Map snapshot) {
    final rawAccounts = snapshot['accounts'];
    if (rawAccounts is! List || rawAccounts.length > AiProvider.values.length) {
      throw AiFailure.storage;
    }
    String? oldActive;
    for (final row in rawAccounts) {
      if (row is! Map) throw AiFailure.storage;
      final providerName = row['provider'];
      final key = row['key'];
      final modelId = row['id'];
      if (providerName is! String || key is! String || modelId is! String) {
        throw AiFailure.storage;
      }
      final provider = AiProvider.values.byName(providerName);
      final id = _newId();
      final account = _Account(
        id: id,
        provider: provider,
        key: key,
        label: provider.label,
        model: AiModel(
          modelId,
          json: row['json'] == true,
          limit: row['limit'] is int ? row['limit'] as int : null,
        ),
        remember: true,
        order: _accounts.length,
      );
      if (!provider.accepts(key) || !provider.validId(modelId)) {
        throw AiFailure.storage;
      }
      _accounts[id] = account;
      if (providerName == snapshot['active']) oldActive = id;
    }
    _primaryId =
        oldActive ?? (_accounts.isEmpty ? null : _sortedAccounts().first.id);
  }

  Future<void> _persist(Map<String, _Account> next, String? primaryId) async {
    final saved = next.values.where((a) => a.remember).toList()
      ..sort((a, b) {
        if (a.id == primaryId) return -1;
        if (b.id == primaryId) return 1;
        return a.order.compareTo(b.order);
      });
    if (saved.isEmpty) {
      if (_accounts.values.any((account) => account.remember)) {
        await _store.clear();
      }
      return;
    }
    try {
      await _store.write(
        jsonEncode({
          'version': 2,
          'primaryId': saved.any((a) => a.id == primaryId)
              ? primaryId
              : saved.first.id,
          'accounts': [
            for (var index = 0; index < saved.length; index++)
              {
                'id': saved[index].id,
                'provider': saved[index].provider.name,
                'key': saved[index].key,
                'label': saved[index].label,
                'modelId': saved[index].model!.id,
                'json': saved[index].model!.json,
                'limit': saved[index].model!.limit,
                'order': index,
              },
          ],
        }),
        const [],
      );
    } catch (_) {
      throw AiFailure.storage;
    }
  }

  @override
  Future<void> setAutoFallbackEnabled(bool enabled) async {
    try {
      await _store.writeAutoFallback(enabled);
      autoFallbackEnabled = enabled;
    } catch (_) {
      throw AiFailure.storage;
    }
  }

  @override
  void discard() {
    if (_lookup != null) _client.cancel(_lookup!);
    _lookup = null;
    _draft = null;
  }

  @override
  Future<AiCatalog> inspect(
    AiProvider provider, {
    String? key,
    String? connectionId,
    bool refresh = false,
  }) async {
    if (!enabled) throw AiFailure.setup;
    if (_saving) throw AiFailure.busy;
    final previous = _draft;
    discard();
    final token = _lookup = Object();
    await initialize();
    if (_lookup != token) throw AiFailure.cancelled;

    _Account? account;
    if (connectionId != null) account = _accounts[connectionId];
    if (account == null && key != null) {
      account = _accounts.values
          .where((a) => a.provider == provider && a.key == key)
          .firstOrNull;
      account ??= _Account(
        id: _newId(),
        provider: provider,
        key: key,
        label: provider.label,
        order: _accounts.length,
      );
    }
    account ??= previous?.provider == provider ? previous : null;
    final activeAccount = _accounts[_activeId];
    if (account == null && activeAccount?.provider == provider) {
      account = activeAccount;
    }
    final primaryAccount = _accounts[_primaryId];
    if (account == null && primaryAccount?.provider == provider) {
      account = primaryAccount;
    }
    if (account == null || account.provider != provider) {
      _lookup = null;
      throw AiFailure.setup;
    }

    _draft = account;
    final cached = account.catalog;
    if (!refresh &&
        cached != null &&
        account.fetched != null &&
        now().difference(account.fetched!) < const Duration(minutes: 15)) {
      _lookup = null;
      return cached;
    }
    try {
      final result = await _client.catalog(provider, account.key, token);
      if (_lookup != token) throw AiFailure.cancelled;
      account.catalog = result;
      account.fetched = now();
      if (account.model != null && !result.incomplete) {
        account.modelUnavailable = result.find(account.model!.id) == null;
        if (account.modelUnavailable && _activeId == account.id) {
          _activeId = null;
        }
      }
      return result;
    } on AiFailure {
      if (_lookup != token) throw AiFailure.cancelled;
      if (key != null && account.model == null) _draft = null;
      rethrow;
    } finally {
      if (_lookup == token) _lookup = null;
    }
  }

  @override
  Future<void> save(
    AiModel model, {
    required bool remember,
    String? label,
    bool makePrimary = true,
  }) async {
    if (_saving || _running != null || _lookup != null) throw AiFailure.busy;
    final draft = _draft;
    if (draft == null || draft.catalog?.find(model.id) != model) {
      throw AiFailure.model;
    }
    final nextLabel = (label ?? draft.label).trim();
    if (!_validLabel(nextLabel)) throw AiFailure.storage;
    if (remember && storageUnavailable) throw AiFailure.storage;

    final account =
        _Account(
            id: draft.id,
            provider: draft.provider,
            key: draft.key,
            label: nextLabel.isEmpty ? draft.provider.label : nextLabel,
            model: model,
            remember: remember,
            order: _accounts[draft.id]?.order ?? _accounts.length,
          )
          ..catalog = draft.catalog
          ..fetched = draft.fetched;
    final next = {..._accounts, account.id: account};
    var nextPrimary = _primaryId;
    if (makePrimary || nextPrimary == null) nextPrimary = account.id;
    _saving = true;
    try {
      await _persist(next, nextPrimary);
      _accounts
        ..clear()
        ..addAll(next);
      _primaryId = nextPrimary;
      _activeId = account.id;
      discard();
    } finally {
      _saving = false;
    }
  }

  @override
  Future<void> select(String connectionId, {bool makePrimary = false}) async {
    await initialize();
    final account = _accounts[connectionId];
    if (account?.model == null) throw AiFailure.setup;
    if (account!.modelUnavailable) throw AiFailure.model;
    if (makePrimary) {
      await setPrimary(connectionId);
      return;
    }
    _activeId = connectionId;
  }

  @override
  Future<void> setPrimary(String connectionId) async {
    await initialize();
    final account = _accounts[connectionId];
    if (account?.model == null) throw AiFailure.setup;
    if (account!.modelUnavailable) throw AiFailure.model;
    if (_saving || _running != null) throw AiFailure.busy;
    _saving = true;
    try {
      await _persist(_accounts, connectionId);
      _primaryId = connectionId;
      _activeId = connectionId;
    } finally {
      _saving = false;
    }
  }

  @override
  Future<void> reorder(List<String> connectionIds) async {
    await initialize();
    if (_saving || _running != null) throw AiFailure.busy;
    final current = _accounts.keys.toSet();
    if (connectionIds.toSet().length != current.length ||
        !connectionIds.toSet().containsAll(current)) {
      throw AiFailure.setup;
    }
    final next = <String, _Account>{};
    for (var index = 0; index < connectionIds.length; index++) {
      final old = _accounts[connectionIds[index]]!;
      next[old.id] =
          _Account(
              id: old.id,
              provider: old.provider,
              key: old.key,
              label: old.label,
              model: old.model,
              remember: old.remember,
              order: index,
            )
            ..catalog = old.catalog
            ..fetched = old.fetched
            ..modelUnavailable = old.modelUnavailable;
    }
    _saving = true;
    try {
      await _persist(next, _primaryId);
      _accounts
        ..clear()
        ..addAll(next);
    } finally {
      _saving = false;
    }
  }

  @override
  Future<void> rename(String connectionId, String label) async {
    await initialize();
    final account = _accounts[connectionId];
    final cleaned = label.trim();
    if (account == null || !_validLabel(cleaned)) throw AiFailure.setup;
    if (_saving || _running != null) throw AiFailure.busy;
    final old = account.label;
    account.label = cleaned;
    _saving = true;
    try {
      await _persist(_accounts, _primaryId);
    } catch (_) {
      account.label = old;
      rethrow;
    } finally {
      _saving = false;
    }
  }

  @override
  Future<void> disconnect(String connectionId) async {
    await initialize();
    if (_saving) throw AiFailure.busy;
    final removed = _accounts[connectionId];
    if (removed == null) return;
    final next = {..._accounts}..remove(connectionId);
    final nextPrimary = _primaryId == connectionId
        ? (next.values.isEmpty ? null : next.values.first.id)
        : _primaryId;
    _saving = true;
    try {
      await _persist(next, nextPrimary);
      _accounts
        ..clear()
        ..addAll(next);
      _primaryId = nextPrimary;
      if (_activeId == connectionId) _activeId = nextPrimary;
      if (_draft?.id == connectionId) discard();
      if (_running != null && _runningConnectionId == connectionId) {
        _client.cancel(_running!);
      }
    } finally {
      _saving = false;
    }
  }

  String? _runningConnectionId;

  @override
  Future<void> reset() async {
    if (!enabled) return;
    await initialize();
    if (_saving) throw AiFailure.busy;
    discard();
    if (_running != null) _client.cancel(_running!);
    _activeId = _primaryId = null;
    _accounts.clear();
    _saving = true;
    try {
      await _store.clear();
      storageUnavailable = false;
    } catch (_) {
      storageUnavailable = true;
      throw AiFailure.storage;
    } finally {
      _saving = false;
    }
  }

  @override
  Future<R> run<R>(
    AiConnection reviewed,
    Future<R> Function(
      AiChunkExecutor executeChunk,
      void Function() checkActive,
    )
    work,
  ) async {
    await initialize();
    if (_running != null || _saving) throw AiFailure.busy;
    final account = _accounts[reviewed.id];
    if (account == null ||
        account.modelUnavailable ||
        _activeId != reviewed.id ||
        account.model?.id != reviewed.model.id) {
      throw AiFailure.setup;
    }
    final token = _running = Object();
    _runningConnectionId = account.id;
    var currentModel = account.model!;
    void check() {
      if (_running != token || _accounts[account.id] != account) {
        throw AiFailure.cancelled;
      }
    }

    Future<T> executeChunk<T>(
      String prompt,
      T Function(String response) decode, {
      required bool autoFallback,
      required Future<void> Function(String modelId) onAttempt,
    }) async {
      check();
      final tried = <String>{};
      AiFailure? lastFailure;
      for (var attempt = 0; attempt < 3; attempt++) {
        final model = currentModel;
        tried.add(model.id);
        try {
          await onAttempt(model.id);
          check();
          final raw = await _client.generate(
            account.provider,
            account.key,
            model,
            prompt,
            token,
          );
          check();
          final value = decode(raw);
          currentModel = model;
          return value;
        } on FormatException {
          lastFailure = AiFailure.invalidOutput;
        } on AiFailure catch (error) {
          check();
          lastFailure = error;
          if (error == AiFailure.model && model.id == account.model?.id) {
            account.modelUnavailable = true;
            if (_activeId == account.id) _activeId = null;
          }
        }

        final retryable =
            lastFailure == AiFailure.rateLimited ||
            lastFailure == AiFailure.model ||
            lastFailure == AiFailure.service ||
            lastFailure == AiFailure.invalidOutput;
        if (!autoFallback || !retryable || attempt == 2) {
          throw lastFailure;
        }
        if (lastFailure == AiFailure.model) {
          try {
            account.catalog = await _client.catalog(
              account.provider,
              account.key,
              token,
            );
            account.fetched = now();
            check();
          } on AiFailure catch (error) {
            check();
            if (error == AiFailure.offline || error == AiFailure.rateLimited) {
              rethrow;
            }
          }
        }
        final candidates =
            account.catalog?.models
                .where(
                  (candidate) =>
                      candidate.text && !tried.contains(candidate.id),
                )
                .toList() ??
            const <AiModel>[];
        candidates.sort((a, b) {
          final score = b.score.compareTo(a.score);
          return score == 0 ? a.id.compareTo(b.id) : score;
        });
        if (candidates.isEmpty) throw lastFailure;
        currentModel = candidates.first;
      }
      throw lastFailure ?? AiFailure.service;
    }

    try {
      return await work(executeChunk, check);
    } finally {
      _running = null;
      _runningConnectionId = null;
    }
  }
}

bool _validId(String value) =>
    value.length <= 64 && RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(value);

bool _validLabel(String value) =>
    value.length <= 80 && !RegExp(r'[\u0000-\u001f\u007f]').hasMatch(value);

String _newId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}
