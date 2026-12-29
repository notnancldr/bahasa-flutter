import 'package:bahasa/core/router/app_routes.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:bahasa/core/widgets/circle_back_button.dart';
import 'package:bahasa/core/widgets/embossed_button/embossed_button.dart';
import 'package:bahasa/core/widgets/step_page_switcher.dart';
import 'package:bahasa/core/widgets/step_progress_header.dart';
import 'package:bahasa/features/decks/decks_dependencies.dart';
import 'package:bahasa/features/login/data/services/model_download_service.dart';
import 'package:bahasa/features/login/domain/entities/ai_model_preference.dart';
import 'package:bahasa/features/settings/domain/repositories/online_ai_repository.dart';
import 'package:bahasa/features/settings/presentation/bloc/online_ai_cubit.dart';
import 'package:bahasa/features/settings/presentation/pages/online_ai_page.dart';
import 'package:bahasa/features/settings/settings_dependencies.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/generate_deck_bloc.dart';
import '../bloc/generate_deck_event.dart';
import '../bloc/generate_deck_state.dart';
import '../../domain/entities/deck_generation_draft.dart';
import '../widgets/deck_generation_country_step.dart';
import '../widgets/deck_generation_description_step.dart';
import '../widgets/deck_generation_difficulty_step.dart';
import '../widgets/deck_generation_error_view.dart';
import '../widgets/deck_generation_name_step.dart';
import '../widgets/deck_generation_progress_view.dart';
import '../widgets/deck_generation_review_step.dart';

/// Full-screen wizard for AI deck generation.
class GenerateDeckPage extends StatelessWidget {
  final GenerateDeckBloc? bloc;

  const GenerateDeckPage({super.key, this.bloc});

  @override
  Widget build(BuildContext context) {
    if (bloc != null) {
      return BlocProvider.value(value: bloc!, child: const _GenerateDeckView());
    }

    if (context.read<GenerateDeckBloc?>() != null) {
      return const _GenerateDeckView();
    }
    return BlocProvider(
      create: (_) => DecksDependencies.createGenerateDeckBloc(),
      child: const _GenerateDeckView(),
    );
  }
}

class _GenerateDeckView extends StatefulWidget {
  const _GenerateDeckView();

  @override
  State<_GenerateDeckView> createState() => _GenerateDeckViewState();
}

class _GenerateDeckViewState extends State<_GenerateDeckView> {
  final _settings = SettingsDependencies.createSettingsRepository();
  bool? _needsSetup;
  AiConnection? _connection;
  late final _cardCount = TextEditingController(
    text: _connection == null ? '50' : '100',
  );

  @override
  void initState() {
    super.initState();
    final bloc = context.read<GenerateDeckBloc>();
    if (bloc.state is GenerateDeckSuccessState) {
      bloc.add(const ConfirmGenerationCompleted());
    } else if (bloc.state is GenerateDeckWizardState) {
      bloc.add(const RestoreGenerationDraftRequested());
    }
    _refreshAvailability();
  }

  Future<void> _refreshAvailability() async {
    final mode = await _settings.getAiModelPreference();
    final online = mode == AiModelType.online;
    if (online) await SettingsDependencies.onlineAi.initialize();
    final connection = online ? SettingsDependencies.onlineAi.active : null;
    final needsSetup = switch (mode) {
      AiModelType.disabled => true,
      AiModelType.online => connection == null,
      AiModelType.local =>
        kIsWeb || !await ModelDownloadService().isModelDownloaded(),
    };
    if (!mounted) return;
    setState(() {
      _needsSetup = needsSetup;
      _connection = connection;
    });
  }

  @override
  void dispose() {
    _cardCount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:c, :t, :l) = WidgetVars.of(context);

    return BlocConsumer<GenerateDeckBloc, GenerateDeckState>(
      listener: (context, state) {
        if (state is GenerateDeckSuccessState) {
          context.go(AppRoutes.deck);
        }
      },
      builder: (context, state) {
        final bloc = context.read<GenerateDeckBloc>();

        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: switch (state) {
                GenerateDeckWizardState() => _buildWizard(context, state, bloc),
                GenerateDeckDraftAvailableState(:final draft) =>
                  _buildRestoredDraft(context, draft, bloc),
                GenerateDeckInProgressState(
                  :final collectedCards,
                  :final totalCards,
                ) =>
                  Column(
                    children: [
                      Text(
                        l.deck_gen_progress_header,
                        style: t.titleMedium?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: c.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: DeckGenerationProgressView(
                          key: ValueKey(state.jobId),
                          progressState: state,
                          collectedCards: collectedCards,
                          totalCards: totalCards,
                          onRunInBackground: () => context.go(AppRoutes.deck),
                        ),
                      ),
                    ],
                  ),
                GenerateDeckErrorState(
                  :final errorMessage,
                  :final issue,
                  :final draftId,
                  :final failedConnectionId,
                  :final readyCardCount,
                  :final requestUncertain,
                ) =>
                  _buildErrorView(
                    context,
                    bloc,
                    errorMessage: errorMessage,
                    issue: issue,
                    draftId: draftId,
                    connectionId: failedConnectionId,
                    readyCardCount: readyCardCount,
                    requestUncertain: requestUncertain,
                  ),
                GenerateDeckSuccessState() => const SizedBox.shrink(),
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildRestoredDraft(
    BuildContext context,
    DeckGenerationDraft draft,
    GenerateDeckBloc bloc,
  ) {
    final WidgetVars(:c, :t, :l) = WidgetVars.of(context);
    final connection = SettingsDependencies.onlineAi.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.deck_gen_draft_title, style: t.headlineSmall),
        const SizedBox(height: 12),
        Text(
          l.deck_gen_cards_collected_progress(
            draft.cards.length,
            draft.request.targetCards,
          ),
        ),
        const SizedBox(height: 12),
        Text(l.deck_gen_draft_help, style: t.bodyMedium),
        if (draft.requestPending || draft.requestUncertain)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              l.deck_gen_draft_pending,
              style: t.bodySmall?.copyWith(color: c.error),
            ),
          ),
        const Spacer(),
        if (connection != null)
          FilledButton(
            onPressed: () => bloc.add(
              ResumeGenerationRequested(
                draftId: draft.id,
                reviewed: connection,
              ),
            ),
            child: Text(l.deck_gen_draft_resume),
          ),
        OutlinedButton(
          onPressed: () => _chooseKeyAndResume(context, bloc, draft.id),
          child: Text(l.deck_gen_error_choose_key),
        ),
        TextButton(
          onPressed: () => _openOnlineAndResume(context, bloc, draft.id),
          child: Text(l.deck_gen_error_add_key),
        ),
        if (draft.cards.isNotEmpty)
          TextButton(
            onPressed: () => bloc.add(SavePartialGenerationRequested(draft.id)),
            child: Text(l.deck_gen_error_save_partial(draft.cards.length)),
          ),
        TextButton(
          onPressed: () => bloc.add(DiscardGenerationDraftRequested(draft.id)),
          child: Text(l.deck_gen_draft_discard),
        ),
        TextButton(
          onPressed: () => context.go(AppRoutes.home),
          child: Text(l.deck_gen_draft_later),
        ),
      ],
    );
  }

  Widget _buildErrorView(
    BuildContext context,
    GenerateDeckBloc bloc, {
    required String errorMessage,
    required AiFailure? issue,
    required String? draftId,
    required String? connectionId,
    required int readyCardCount,
    required bool requestUncertain,
  }) {
    final WidgetVars(:l) = WidgetVars.of(context);
    final isOffline = issue == AiFailure.offline;
    final isAuthFailure = issue == AiFailure.invalidKey;
    return Column(
      children: [
        Text(l.deck_gen_progress_header),
        const SizedBox(height: 16),
        Expanded(
          child: DeckGenerationErrorView(
            errorMessage: issue?.message(l) ?? errorMessage,
            requestUncertain: requestUncertain,
            readyCardCount: readyCardCount,
            onBackToHome: () => context.go(AppRoutes.home),
            onSettings: draftId == null && issue != null
                ? () => context.push(AppRoutes.settingsAi)
                : null,
            onTryAnotherModel:
                draftId != null &&
                    !isAuthFailure &&
                    !isOffline &&
                    connectionId != null
                ? () => _openOnlineAndResume(
                    context,
                    bloc,
                    draftId,
                    connectionId: connectionId,
                  )
                : null,
            onChooseKey: draftId != null && !isOffline
                ? () => _chooseKeyAndResume(context, bloc, draftId)
                : null,
            onAddKey: draftId != null && !isOffline
                ? () => _openOnlineAndResume(context, bloc, draftId)
                : null,
            onSavePartial: draftId != null && readyCardCount > 0
                ? () => bloc.add(SavePartialGenerationRequested(draftId))
                : null,
            onDiscardDraft: draftId != null
                ? () => bloc.add(DiscardGenerationDraftRequested(draftId))
                : null,
          ),
        ),
      ],
    );
  }

  Future<void> _openOnlineAndResume(
    BuildContext context,
    GenerateDeckBloc bloc,
    String draftId, {
    String? connectionId,
  }) async {
    final online = SettingsDependencies.onlineAi;
    final saved = await OnlineAiPage.open(
      context,
      online,
      connectionId: connectionId,
    );
    if (!mounted || !saved) return;
    final connection = online.active;
    if (connection != null) {
      bloc.add(
        ResumeGenerationRequested(draftId: draftId, reviewed: connection),
      );
    }
  }

  Future<void> _chooseKeyAndResume(
    BuildContext context,
    GenerateDeckBloc bloc,
    String draftId,
  ) async {
    final online = SettingsDependencies.onlineAi;
    final connections = online.connections
        .where((connection) => connection.isAvailable)
        .toList();
    const addNew = '__add_new_connection__';
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final WidgetVars(:l) = WidgetVars.of(context);
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final connection in connections)
                ListTile(
                  leading: Icon(
                    connection.id == online.primary?.id
                        ? Icons.star
                        : Icons.key,
                  ),
                  title: Text(connection.label),
                  subtitle: Text(
                    '${connection.provider.label} · ${connection.model.id}',
                  ),
                  onTap: () => Navigator.pop(context, connection.id),
                ),
              ListTile(
                leading: const Icon(Icons.add),
                title: Text(l.deck_gen_error_add_key),
                onTap: () => Navigator.pop(context, addNew),
              ),
            ],
          ),
        );
      },
    );
    if (!mounted || selected == null) return;
    if (selected == addNew) {
      await _openOnlineAndResume(this.context, bloc, draftId);
      return;
    }
    await online.select(selected);
    final connection = online.active;
    if (connection != null) {
      bloc.add(
        ResumeGenerationRequested(draftId: draftId, reviewed: connection),
      );
    }
  }

  Widget _buildWizard(
    BuildContext context,
    GenerateDeckWizardState state,
    GenerateDeckBloc bloc,
  ) {
    final WidgetVars(:c, :t, :l) = WidgetVars.of(context);
    final isReviewStep = state.step == 4;
    if (_needsSetup == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_needsSetup!) {
      return ListView(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: CircleBackButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.deck);
                }
              },
            ),
          ),
          const SizedBox(height: 24),
          Text(l.deck_gen_appbar_title, style: t.headlineSmall),
          const SizedBox(height: 12),
          Text(
            kIsWeb ? l.ai_webUnavailable : l.ai_setupRequired,
            style: t.bodyMedium,
          ),
          const SizedBox(height: 24),
          EmbossedButton(
            kIsWeb ? l.deck_import_title : l.settings_ai_title,
            onPressed: () async {
              if (kIsWeb) {
                context.push(AppRoutes.deckImport);
              } else {
                await context.push(AppRoutes.settingsAi);
                if (mounted) await _refreshAvailability();
              }
            },
          ),
        ],
      );
    }

    return PopScope(
      canPop: state.step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          bloc.add(const PreviousStepRequested());
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Navigation / Progress
          if (!isReviewStep)
            StepProgressHeader(
              current: state.step,
              total: 4,
              title: l.deck_gen_appbar_title,
              onBack: () {
                if (state.step == 0) {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.home);
                  }
                } else {
                  bloc.add(const PreviousStepRequested());
                }
              },
            )
          else
            Row(
              children: [
                CircleBackButton(
                  onPressed: () => bloc.add(const PreviousStepRequested()),
                ),
                Expanded(
                  child: Text(
                    l.deck_gen_appbar_title,
                    style: t.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: c.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          const SizedBox(height: 16),

          // Main Step Content
          Expanded(
            child: isReviewStep
                ? DeckGenerationReviewStep(
                    state: state,
                    countController: _cardCount,
                    connection: _connection,
                    onEditStep: (stepIdx) =>
                        bloc.add(JumpToStepRequested(stepIdx)),
                    onCreateDeck: (target) {
                      FocusScope.of(context).unfocus();
                      bloc.add(
                        SubmitGenerationRequested(
                          targetCards: target,
                          reviewed: _connection,
                        ),
                      );
                    },
                    onCancel: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.home);
                      }
                    },
                  )
                : Column(
                    children: [
                      Expanded(
                        child: StepPageSwitcher(
                          currentStep: state.step,
                          child: switch (state.step) {
                            0 => DeckGenerationNameStep(
                              key: const ValueKey('gen-name-step'),
                              initialValue: state.name,
                              onChanged: (val) =>
                                  bloc.add(DeckNameChanged(val)),
                            ),
                            1 => DeckGenerationCountryStep(
                              key: const ValueKey('gen-country-step'),
                              selectedLanguage: state.language,
                              onLanguageSelected: (val) =>
                                  bloc.add(DeckCountryChanged(val)),
                            ),
                            2 => DeckGenerationDifficultyStep(
                              key: const ValueKey('gen-difficulty-step'),
                              selectedDifficulty: state.difficulty,
                              onDifficultySelected: (val) =>
                                  bloc.add(DeckDifficultyChanged(val)),
                            ),
                            3 => DeckGenerationDescriptionStep(
                              key: const ValueKey('gen-desc-step'),
                              initialValue: state.description,
                              onChanged: (val) =>
                                  bloc.add(DeckDescriptionChanged(val)),
                            ),
                            _ => const SizedBox.shrink(),
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      EmbossedButton(
                        l.deck_continue,
                        onPressed: state.canProceedToNext
                            ? () => bloc.add(const NextStepRequested())
                            : null,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
