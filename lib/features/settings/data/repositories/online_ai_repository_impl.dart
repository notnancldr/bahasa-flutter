import 'dart:convert';

import '../../domain/repositories/online_ai_repository.dart';
import '../datasources/ai_key_store.dart';
import '../datasources/online_ai_client.dart';

class _Account {
  _Account(this.provider, this.key, [this.selection]);
  final AiProvider provider;
  final String key;
  final AiConnection? selection;
  AiCatalog? catalog;
  DateTime? fetched;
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
  final _accounts = <AiProvider, _Account>{};
  Future<void>? _loading;
  _Account? _draft;
  Object? _lookup, _running;
  bool _saving = false;

  @override
  AiConnection? active;
  @override
  bool storageUnavailable = false;
  @override
  AiConnection? get inspectedConnection => _draft?.selection;
  @override
  Iterable<AiConnection> get connections =>
      _accounts.values.map((a) => a.selection!);

  @override
  Future<void> initialize() => _loading ??= _restore();

  Future<void> _restore() async {
    if (!enabled) return;
    try {
      final data = await _store.read();
      if (data == null) return;
      final snapshot = jsonDecode(data) as Map;
      final restored = <AiProvider, _Account>{};
      for (final row in snapshot['accounts'] as List) {
        final provider = AiProvider.values.byName(row['provider']);
        final key = row['key'] as String;
        final model = AiModel(
          row['id'],
          json: row['json'],
          limit: row['limit'],
        );
        if (!provider.accepts(key) || !provider.validId(model.id)) {
          throw AiFailure.storage;
        }
        restored[provider] = _Account(
          provider,
          key,
          AiConnection(provider, model, true),
        );
      }
      _accounts.addAll(restored);
      active = connections
          .where((c) => c.provider.name == snapshot['active'])
          .firstOrNull;
    } catch (_) {
      storageUnavailable = true;
    }
  }

  Future<void> _persist(
    Map<AiProvider, _Account> next,
    AiConnection? selected,
  ) async {
    final saved = next.values.where((a) => a.selection!.remember);
    if (saved.isEmpty && !connections.any((c) => c.remember)) return;
    try {
      if (saved.isEmpty) {
        await _store.clear();
      } else {
        await _store.write(
          jsonEncode({
            'active': selected?.remember == true
                ? selected!.provider.name
                : null,
            'accounts': [
              for (final a in saved)
                {
                  'provider': a.provider.name,
                  'key': a.key,
                  'id': a.selection!.model.id,
                  'json': a.selection!.model.json,
                  'limit': a.selection!.model.limit,
                },
            ],
          }),
          saved.map((a) => a.provider.name).toList(),
        );
      }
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
    bool refresh = false,
  }) async {
    if (!enabled) throw AiFailure.setup;
    if (_saving) throw AiFailure.busy;
    final previous = _draft;
    discard();
    final token = _lookup = Object();
    await initialize();
    if (_lookup != token) throw AiFailure.cancelled;
    final stored = _accounts[provider];
    final account = key != null
        ? (key == stored?.key ? stored : _Account(provider, key))
        : (previous?.provider == provider ? previous : stored);
    if (account == null) {
      _lookup = null;
      throw AiFailure.setup;
    }
    _draft = account;
    final catalog = account.catalog;
    if (!refresh &&
        key == null &&
        catalog != null &&
        now().difference(account.fetched!) < const Duration(minutes: 15)) {
      _lookup = null;
      return catalog;
    }
    try {
      final result = await _client.catalog(provider, account.key, token);
      if (_lookup != token) throw AiFailure.cancelled;
      account.catalog = result;
      account.fetched = now();
      if (!result.incomplete &&
          result.find(account.selection?.model.id) == null) {
        await _invalidate(account);
      }
      return result;
    } on AiFailure catch (error) {
      if (_lookup != token) throw AiFailure.cancelled;
      if (key != null) _draft = null;
      if (error == AiFailure.empty) {
        account.catalog = null;
        await _invalidate(account);
      }
      rethrow;
    } finally {
      if (_lookup == token) _lookup = null;
    }
  }

  Future<void> _invalidate(_Account account) async {
    if (active == null || active != account.selection) return;
    active = null;
    _saving = true;
    try {
      await _persist(_accounts, null);
    } finally {
      _saving = false;
    }
  }

  @override
  Future<void> save(AiModel model, {required bool remember}) async {
    if (_saving || _running != null || _lookup != null) throw AiFailure.busy;
    final draft = _draft;
    if (draft == null || draft.catalog?.find(model.id) != model) {
      throw AiFailure.model;
    }
    if (remember && storageUnavailable) throw AiFailure.storage;
    final selection = AiConnection(draft.provider, model, remember);
    final account = _Account(draft.provider, draft.key, selection)
      ..catalog = draft.catalog
      ..fetched = draft.fetched;
    _saving = true;
    try {
      await _persist({..._accounts, account.provider: account}, selection);
      _accounts[account.provider] = account;
      active = selection;
      discard();
    } finally {
      _saving = false;
    }
  }

  @override
  Future<void> disconnect(AiProvider provider) async {
    await initialize();
    if (_saving) throw AiFailure.busy;
    discard();
    final next = {..._accounts}..remove(provider);
    if (active?.provider == provider) {
      active = null;
      if (_running != null) _client.cancel(_running!);
    }
    _saving = true;
    try {
      await _persist(next, active);
      _accounts.remove(provider);
    } finally {
      _saving = false;
    }
  }

  @override
  Future<void> reset() async {
    if (!enabled) return;
    await initialize();
    if (_saving) throw AiFailure.busy;
    discard();
    if (_running != null) _client.cancel(_running!);
    active = null;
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
  Future<T> run<T>(
    AiConnection reviewed,
    Future<T> Function(
      Future<String> Function(String) generate,
      void Function() checkActive,
    )
    work,
  ) async {
    if (_running != null || _saving) throw AiFailure.busy;
    if (active != reviewed) throw AiFailure.setup;
    final account = _accounts[reviewed.provider]!;
    final token = _running = Object();
    void check() {
      if (_running != token || _accounts[reviewed.provider] != account) {
        throw AiFailure.cancelled;
      }
    }

    Future<String> generate(String prompt) async {
      check();
      if (active != reviewed) throw AiFailure.cancelled;
      try {
        final output = await _client.generate(
          reviewed.provider,
          account.key,
          reviewed.model,
          prompt,
          token,
        );
        check();
        return output;
      } on AiFailure catch (error) {
        check();
        if (error == AiFailure.model) {
          account.catalog = null;
          await _invalidate(account);
          check();
          // Refresh the catalog only. Another POST needs a new review.
          try {
            final latest = await _client.catalog(
              account.provider,
              account.key,
              token,
            );
            check();
            // A catalog may still advertise a model rejected for this key.
            account.catalog = AiCatalog(
              latest.models.where((model) => model.id != reviewed.model.id),
              incomplete: latest.incomplete,
            );
            account.fetched = now();
          } on AiFailure {
            check();
          }
        }
        rethrow;
      }
    }

    try {
      return await work(generate, check);
    } finally {
      _running = null;
    }
  }
}
