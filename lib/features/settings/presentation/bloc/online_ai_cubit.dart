import 'package:bahasa/l10n/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/online_ai_repository.dart';

class OnlineAiState {
  const OnlineAiState({
    this.busy = false,
    this.catalog,
    this.failure,
    this.saved = false,
  });
  final bool busy, saved;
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
        ),
      );
    }
  }

  void discard() {
    _revision++;
    repository.discard();
    emit(const OnlineAiState());
  }

  Future<void> load(
    AiProvider provider, {
    String? key,
    bool refresh = false,
  }) async {
    final revision = ++_revision;
    final previous = refresh ? state.catalog : null;
    emit(OnlineAiState(busy: true, catalog: previous));
    try {
      final result = await repository.inspect(
        provider,
        key: key,
        refresh: refresh,
      );
      if (revision == _revision && !isClosed) {
        emit(OnlineAiState(catalog: result));
      }
    } on AiFailure catch (error) {
      if (revision == _revision && !isClosed) {
        emit(
          OnlineAiState(
            catalog: error == AiFailure.empty ? null : previous,
            failure: error,
          ),
        );
      }
    }
  }

  Future<void> save(AiModel model, bool remember) =>
      _update(() => repository.save(model, remember: remember), saving: true);

  Future<void> disconnect(AiProvider provider) =>
      _update(() => repository.disconnect(provider));

  Future<void> _update(
    Future<void> Function() action, {
    bool saving = false,
  }) async {
    if (state.busy) return;
    final catalog = state.catalog;
    emit(OnlineAiState(busy: true, catalog: catalog));
    try {
      await action();
      if (!isClosed) emit(OnlineAiState(saved: saving));
    } on AiFailure catch (error) {
      if (!isClosed) emit(OnlineAiState(catalog: catalog, failure: error));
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
      AiFailure.offline => l.ai_offline,
      AiFailure.timeout => l.ai_timeout,
      AiFailure.service => l.ai_service,
      AiFailure.empty => l.ai_empty,
      AiFailure.invalidOutput => l.ai_invalidOutput,
      AiFailure.storage => l.ai_storage,
      AiFailure.cancelled => l.ai_cancelled,
      AiFailure.busy => l.ai_busy,
      AiFailure.setup => l.ai_setupRequired,
      AiFailure.dailyLimit => l.ai_feature_daily_limit,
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
