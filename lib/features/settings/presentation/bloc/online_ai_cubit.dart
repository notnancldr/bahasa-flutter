import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/online_ai_repository.dart';

class OnlineAiState {
  const OnlineAiState({
    this.busy = false,
    this.catalog,
    this.failure,
    this.saved = false,
    this.autoFallback = false,
    this.checkId,
    this.newPrimary,
  });
  final bool busy, saved, autoFallback;
  final int? checkId;
  final String? newPrimary;
  final AiCatalog? catalog;
  final AiFailure? failure;
}

class OnlineAiCubit extends Cubit<OnlineAiState> {
  OnlineAiCubit(this.repository) : super(const OnlineAiState(busy: true));
  final OnlineAiRepository repository;
  int _revision = 0;

  Future<void> initialize() async {
    await repository.initialize();
    if (!isClosed) {
      emit(
        OnlineAiState(
          failure: repository.storageUnavailable ? AiFailure.storage : null,
          autoFallback: repository.autoFallbackEnabled,
        ),
      );
    }
  }

  void discard() {
    _revision++;
    repository.discard();
    emit(OnlineAiState(autoFallback: repository.autoFallbackEnabled));
  }

  Future<void> load(
    AiProvider provider, {
    String? key,
    String? connectionId,
    bool refresh = false,
  }) async {
    final revision = ++_revision;
    final checkId = key != null && !refresh ? revision : null;
    final previous = refresh ? state.catalog : null;
    emit(
      OnlineAiState(
        busy: true,
        catalog: previous,
        checkId: checkId,
        autoFallback: repository.autoFallbackEnabled,
      ),
    );
    try {
      final result = await repository.inspect(
        provider,
        key: key,
        connectionId: connectionId,
        refresh: refresh,
      );
      if (revision == _revision && !isClosed) {
        emit(
          OnlineAiState(
            catalog: result,
            checkId: checkId,
            autoFallback: repository.autoFallbackEnabled,
          ),
        );
      }
    } on AiFailure catch (error) {
      if (revision == _revision && !isClosed) {
        emit(
          OnlineAiState(
            catalog: error == AiFailure.empty ? null : previous,
            failure: error,
            checkId: checkId,
            autoFallback: repository.autoFallbackEnabled,
          ),
        );
      }
    }
  }

  Future<void> save(
    AiModel model,
    bool remember, {
    String? label,
    bool makePrimary = true,
  }) => _update(
    () => repository.save(
      model,
      remember: remember,
      label: label,
      makePrimary: makePrimary,
    ),
    saving: true,
  );

  Future<void> disconnect(String connectionId) =>
      _update(() => repository.disconnect(connectionId));

  Future<void> setPrimary(String connectionId) =>
      _update(() => repository.setPrimary(connectionId));

  Future<void> reorder(List<String> ids) =>
      _update(() => repository.reorder(ids));

  Future<void> rename(String id, String label) =>
      _update(() => repository.rename(id, label));

  Future<void> setAutoFallback(bool enabled) =>
      _update(() => repository.setAutoFallbackEnabled(enabled));

  Future<void> _update(
    Future<void> Function() action, {
    bool saving = false,
  }) async {
    if (state.busy) return;
    final oldPrimary = repository.primary?.id;
    final catalog = state.catalog;
    emit(
      OnlineAiState(
        busy: true,
        catalog: catalog,
        autoFallback: repository.autoFallbackEnabled,
      ),
    );
    try {
      await action();
      if (!isClosed) {
        emit(
          OnlineAiState(
            saved: saving,
            newPrimary:
                oldPrimary != null && oldPrimary != repository.primary?.id
                ? repository.primary?.id
                : null,
            autoFallback: repository.autoFallbackEnabled,
          ),
        );
      }
    } on AiFailure catch (error) {
      if (!isClosed) {
        emit(
          OnlineAiState(
            catalog: catalog,
            failure: error,
            autoFallback: repository.autoFallbackEnabled,
          ),
        );
      }
    }
  }

  @override
  Future<void> close() {
    repository.discard();
    return super.close();
  }
}

extension AiFailureMessage on AiFailure {
  String message(AppLocalizations l, {bool catalog = false}) {
    final reason = switch (this) {
      AiFailure.invalidKey => l.ai_invalidKey,
      AiFailure.permission => catalog ? l.ai_catalogDenied : l.ai_permission,
      AiFailure.model => l.ai_model,
      AiFailure.quota => l.ai_quota,
      AiFailure.rateLimited => l.ai_rateLimited,
      AiFailure.offline => l.ai_offline,
      AiFailure.timeout => l.ai_timeout,
      AiFailure.service => l.ai_service,
      AiFailure.empty => l.ai_empty,
      AiFailure.invalidOutput => l.ai_invalidOutput,
      AiFailure.storage => l.ai_storage,
      AiFailure.cancelled => l.ai_cancelled,
      AiFailure.busy => l.ai_busy,
      AiFailure.setup => l.ai_setupRequired,
      AiFailure.incompleteDeck => l.deck_gen_incomplete,
      AiFailure.uncertain => l.ai_uncertain,
    };
    if (!catalog &&
        const [
          AiFailure.offline,
          AiFailure.timeout,
          AiFailure.service,
          AiFailure.invalidOutput,
        ].contains(this)) {
      return '$reason ${l.ai_uncertain}';
    }
    return reason;
  }
}
