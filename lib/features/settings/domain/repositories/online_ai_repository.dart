enum AiProvider {
  groq('Groq', 'api.groq.com', '/openai/v1', 'gsk_'),
  gemini('Gemini', 'generativelanguage.googleapis.com', '/v1beta', 'AIza'),
  claude('Claude', 'api.anthropic.com', '/v1', 'sk-ant-api'),
  openRouter('OpenRouter', 'openrouter.ai', '/api/v1', 'sk-or-v1-');

  const AiProvider(this.label, this.host, this.base, this.prefix);
  final String label, host, base, prefix;

  static AiProvider? suggest(String input) {
    final key = input.trim();
    if (key.startsWith('AQ.')) return gemini;
    return values.where((p) => key.startsWith(p.prefix)).firstOrNull;
  }

  bool accepts(String key) {
    final hint = suggest(key);
    return (hint == null || hint == this) &&
        RegExp(r'^[!-~]{1,4096}$').hasMatch(key);
  }

  bool validId(String id) =>
      id.length <= 200 &&
      id
          .split('/')
          .every(
            (s) => RegExp(r'^[a-zA-Z0-9_][a-zA-Z0-9._:@+-]*$').hasMatch(s),
          ) &&
      (this != gemini || !id.contains('/') && !id.contains(':'));
}

class AiModel {
  const AiModel(
    this.id, {
    this.label,
    this.text = false,
    this.json = false,
    this.limit,
  });
  final String id;
  final String? label;
  final bool text, json;
  final int? limit;

  // Leave room for the JSON envelope within the model’s output budget.
  int get cardsPerChunk => const [25, 20, 10, 5].firstWhere(
    (size) => limit == null || limit! >= size * 160 + 96,
    orElse: () => 5,
  );

  int get score =>
      (json ? 2 : 0) + (limit != null && cardsPerChunk == 25 ? 1 : 0);
}

class AiCatalog {
  AiCatalog(Iterable<AiModel> items, {this.incomplete = false})
    : models = List.unmodifiable(
        items.toList()..sort((a, b) => a.id.compareTo(b.id)),
      );
  final List<AiModel> models;
  final bool incomplete;

  AiModel? find(String? id) => models.where((m) => m.id == id).firstOrNull;

  AiModel? recommend() {
    AiModel? best;
    for (final model in models) {
      if (!model.text || (model.limit ?? 8192) < 896) continue;
      if (best == null || model.score > best.score) best = model;
    }
    return best;
  }
}

/// Safe to show in UI. Identity pins the reviewed connection, even on key rotation.
class AiConnection {
  const AiConnection(
    this.provider,
    this.model,
    this.remember, {
    this.id = '',
    this.label = '',
    this.isPrimary = false,
    this.order = 0,
    this.isAvailable = true,
  });

  final String id;
  final AiProvider provider;
  final AiModel model;
  final bool remember;
  final String label;
  final bool isPrimary;
  final int order;
  final bool isAvailable;

  AiConnection copyWith({
    String? id,
    AiProvider? provider,
    AiModel? model,
    bool? remember,
    String? label,
    bool? isPrimary,
    int? order,
    bool? isAvailable,
  }) => AiConnection(
    provider ?? this.provider,
    model ?? this.model,
    remember ?? this.remember,
    id: id ?? this.id,
    label: label ?? this.label,
    isPrimary: isPrimary ?? this.isPrimary,
    order: order ?? this.order,
    isAvailable: isAvailable ?? this.isAvailable,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AiConnection &&
          id == other.id &&
          provider == other.provider &&
          model.id == other.model.id &&
          model.json == other.model.json &&
          model.limit == other.model.limit &&
          remember == other.remember &&
          label == other.label &&
          isPrimary == other.isPrimary &&
          order == other.order &&
          isAvailable == other.isAvailable;

  @override
  int get hashCode => Object.hash(
    id,
    provider,
    model.id,
    model.json,
    model.limit,
    remember,
    label,
    isPrimary,
    order,
    isAvailable,
  );
}

enum AiFailure implements Exception {
  invalidKey,
  permission,
  model,
  quota,
  rateLimited,
  offline,
  timeout,
  service,
  empty,
  invalidOutput,
  storage,
  cancelled,
  busy,
  setup,
  incompleteDeck,
  uncertain,
}

abstract interface class OnlineAiRepository {
  Future<void> initialize();
  AiConnection? get active;
  AiConnection? get primary;
  AiConnection? get inspectedConnection;
  Iterable<AiConnection> get connections;
  bool get storageUnavailable;
  bool get autoFallbackEnabled;
  Future<void> setAutoFallbackEnabled(bool enabled);
  Future<AiCatalog> inspect(
    AiProvider provider, {
    String? key,
    String? connectionId,
    bool refresh = false,
  });
  void discard();
  Future<void> save(
    AiModel model, {
    required bool remember,
    String? label,
    bool makePrimary = true,
  });
  Future<void> select(String connectionId, {bool makePrimary = false});
  Future<void> setPrimary(String connectionId);
  Future<void> reorder(List<String> connectionIds);
  Future<void> rename(String connectionId, String label);
  Future<void> disconnect(String connectionId);
  Future<void> reset();

  Future<T> run<T>(
    AiConnection reviewed,
    Future<T> Function(
      AiChunkExecutor executeChunk,
      void Function() checkActive,
    )
    work,
  );
}

typedef AiChunkExecutor = Future<T> Function<T>(
  String prompt,
  T Function(String response) decode, {
  required bool autoFallback,
  required Future<void> Function(String modelId) onAttempt,
});
