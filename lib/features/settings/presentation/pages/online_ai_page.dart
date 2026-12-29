import 'package:bahasa/core/widgets/answer_feedback.dart';
import 'package:flutter/services.dart';
import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/online_ai_repository.dart';
import '../../settings_dependencies.dart';
import '../bloc/online_ai_cubit.dart';
import '../widgets/connection_feedback.dart';

/// Shared by onboarding and settings. Only a successful save returns true.
class OnlineAiPage extends StatefulWidget {
  const OnlineAiPage({super.key, required this.repository, this.connectionId});
  final OnlineAiRepository repository;
  final String? connectionId;

  static Future<bool> open(
    BuildContext context,
    OnlineAiRepository repository, {
    String? connectionId,
  }) async {
    if (!SettingsDependencies.supportsOnlineAi) return false;
    return await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => OnlineAiPage(
              repository: repository,
              connectionId: connectionId,
            ),
          ),
        ) ??
        false;
  }

  @override
  State<OnlineAiPage> createState() => _OnlineAiPageState();
}

class _OnlineAiPageState extends State<OnlineAiPage> {
  late final _cubit = OnlineAiCubit(widget.repository)..initialize();
  final _key = TextEditingController();
  final _label = TextEditingController();
  AiProvider? _provider, _manual;
  AiModel? _selected, _suggestion;
  String? _previous;
  String _query = '';
  bool _remember = false;
  bool _makePrimary = true;

  @override
  void initState() {
    super.initState();
    final connectionId = widget.connectionId;
    if (connectionId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final connection = widget.repository.connections
            .where((item) => item.id == connectionId)
            .firstOrNull;
        if (connection != null) _openSaved(connection);
      });
    }
  }

  @override
  void dispose() {
    _key.clear();
    _key.dispose();
    _label.dispose();
    _cubit.close();
    super.dispose();
  }

  void _reset() {
    _key.clear();
    _label.clear();
    _provider = _manual = null;
    _previous = null;
    _remember = false;
    _makePrimary = true;
    _selected = _suggestion = null;
    _query = '';
    _cubit.discard();
  }

  void _openSaved(AiConnection connection) {
    _reset();
    _provider = connection.provider;
    _previous = connection.model.id;
    _label.text = connection.label;
    _remember = connection.remember;
    _makePrimary = connection.isPrimary;
    _cubit.load(connection.provider, connectionId: connection.id);
  }

  void _onChange(BuildContext context, OnlineAiState state) {
    if (state.newPrimary != null && !MediaQuery.disableAnimationsOf(context)) {
      HapticFeedback.selectionClick();
    }
    if (state.saved) {
      Navigator.pop(context, true);
      return;
    }
    if (state.busy) return;
    if (state.checkId != null &&
        state.failure == AiFailure.invalidKey &&
        !MediaQuery.disableAnimationsOf(context)) {
      HapticFeedback.mediumImpact();
    }
    if (state.failure != null) {
      if (state.catalog == null) {
        _remember = false;
        _selected = null;
        _previous = null;
      }
      return;
    }
    final catalog = state.catalog;
    if (catalog == null) return;
    final existing = widget.repository.inspectedConnection;
    if (_key.text.isNotEmpty) {
      _previous = existing?.model.id;
      if (existing != null) _label.text = existing.label;
      _remember = existing?.remember ?? false;
    }
    _key.clear();
    final wanted = _selected?.id ?? _previous;
    _suggestion = catalog.recommend();
    _selected = wanted == null ? _suggestion : catalog.find(wanted);
    _query = '';
  }

  @override
  Widget build(BuildContext context) {
    final WidgetVars(:l, :t, :c) = WidgetVars.of(context);
    return BlocConsumer<OnlineAiCubit, OnlineAiState>(
      bloc: _cubit,
      listener: _onChange,
      builder: (context, state) {
        final catalog = state.catalog;
        final provider = _provider;
        final models =
            catalog?.models
                .where(
                  (m) =>
                      '${m.id} ${m.label ?? ''}'.toLowerCase().contains(_query),
                )
                .toList() ??
            [];
        return Scaffold(
          appBar: AppBar(title: Text(l.ai_manage)),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.busy && state.checkId == null)
                      LinearProgressIndicator(
                        value: MediaQuery.disableAnimationsOf(context)
                            ? 0
                            : null,
                      ),
                    SwitchListTile.adaptive(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      title: Text(l.ai_autoFallback),
                      subtitle: Text(l.ai_autoFallbackHint),
                      value: state.autoFallback,
                      onChanged: state.busy ? null : _cubit.setAutoFallback,
                    ),
                    Expanded(
                      child: CustomScrollView(
                        key: ValueKey(catalog),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (state.failure case final error?)
                                    Semantics(
                                      liveRegion: true,
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 12,
                                        ),
                                        child: Text(
                                          error.message(l, catalog: true),
                                          style: t.bodyMedium?.copyWith(
                                            color: c.error,
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (catalog == null) ...[
                                    ..._connectionForm(state),
                                  ] else if (provider != null) ...[
                                    ..._catalogHeader(provider, catalog, state),
                                    if (models.isEmpty)
                                      Text(
                                        catalog.models.isEmpty
                                            ? l.ai_empty
                                            : l.ai_noMatch,
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          SliverList.builder(
                            itemCount: models.length,
                            itemBuilder: (context, i) {
                              final m = models[i];
                              return _modelTile(m, state.busy);
                            },
                          ),
                        ],
                      ),
                    ),
                    if (catalog != null)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            if (_selected != null)
                              Text(
                                _selected!.id,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: state.busy || _selected == null
                                    ? null
                                    : () => _cubit.save(
                                        _selected!,
                                        _remember,
                                        label: _label.text,
                                        makePrimary: _makePrimary,
                                      ),
                                child: Text(l.ai_save),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _connectionForm(OnlineAiState state) {
    final WidgetVars(:l, :t, :c) = WidgetVars.of(context);
    final provider = _provider;
    final connections = widget.repository.connections.toList();
    final conflict =
        provider != null &&
        _key.text.trim().isNotEmpty &&
        !provider.accepts(_key.text.trim());
    return [
      for (var index = 0; index < connections.length; index++)
        _connectionTile(connections[index], index, connections, state),
      if (connections.isNotEmpty) const Divider(height: 32),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: state.busy ? null : _reset,
          icon: const Icon(Icons.add),
          label: Text(l.ai_addConnection),
        ),
      ),
      Text(l.ai_catalogNotice, style: t.bodyMedium),
      const SizedBox(height: 16),
      TextField(
        key: const ValueKey('connection-label'),
        controller: _label,
        enabled: !state.busy,
        maxLength: 80,
        decoration: InputDecoration(
          labelText: l.ai_connectionLabel,
          prefixIcon: const Icon(Icons.label_outline),
          border: const OutlineInputBorder(),
          counterText: '',
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        key: const ValueKey('api-key'),
        controller: _key,
        enabled: !state.busy,
        obscureText: true,
        enableSuggestions: false,
        autocorrect: false,
        enableIMEPersonalizedLearning: false,
        autofillHints: null,
        keyboardType: TextInputType.visiblePassword,
        decoration: InputDecoration(
          labelText: l.ai_key,
          prefixIcon: const Icon(Icons.key),
          border: const OutlineInputBorder(),
        ),
        onChanged: (input) {
          _cubit.discard();
          setState(() {
            _previous = null;
            final hint = AiProvider.suggest(input);
            _provider = input.isEmpty ? null : hint ?? _manual;
          });
        },
      ),
      const SizedBox(height: 16),
      DropdownButtonFormField<AiProvider>(
        key: ValueKey(provider),
        initialValue: provider,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: l.ai_provider,
          border: const OutlineInputBorder(),
        ),
        items: [
          for (final p in AiProvider.values)
            DropdownMenuItem(value: p, child: Text(p.label)),
        ],
        onChanged: state.busy
            ? null
            : (value) {
                _cubit.discard();
                setState(() {
                  _provider = _manual = value;
                  if (_label.text.trim().isEmpty && value != null) {
                    _label.text = value.label;
                  }
                });
              },
      ),
      if (conflict)
        Text(l.ai_conflict, style: t.bodySmall?.copyWith(color: c.error)),
      const SizedBox(height: 20),
      ConnectionButton(
        checking: state.busy && state.checkId != null,
        rejected: state.failure == AiFailure.invalidKey ? state.checkId : null,
        onPressed:
            state.busy ||
                provider == null ||
                _key.text.trim().isEmpty ||
                conflict
            ? null
            : () {
                FocusScope.of(context).unfocus();
                _cubit.load(provider, key: _key.text.trim());
              },
        label: provider == null
            ? l.ai_button_continue_online
            : '${l.ai_connect(provider.label)}\n${provider.host}',
      ),
    ];
  }

  Widget _connectionTile(
    AiConnection entry,
    int index,
    List<AiConnection> connections,
    OnlineAiState state,
  ) {
    final WidgetVars(:l) = WidgetVars.of(context);
    final active = entry.id == widget.repository.active?.id;
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        l.ai_primary,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: Theme.of(context).colorScheme.onPrimaryContainer),
      ),
    );
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: state.busy ? null : () => _openSaved(entry),
      leading: Icon(active ? Icons.check_circle : Icons.cloud_outlined),
      title: Text(entry.label.isEmpty ? entry.provider.label : entry.label),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              entry.provider.label,
              entry.model.id,
              if (!entry.isAvailable) l.ai_missing,
              if (active) l.ai_active,
              if (!entry.remember) l.ai_session,
            ].join(' · '),
          ),
          if (entry.isPrimary)
            state.newPrimary == entry.id
                ? AnswerFeedback(
                    key: ValueKey(entry.id),
                    success: true,
                    child: badge,
                  )
                : badge,
        ],
      ),
      trailing: PopupMenuButton<String>(
        enabled: !state.busy,
        onSelected: (action) async {
          switch (action) {
            case 'primary':
              await _cubit.setPrimary(entry.id);
            case 'up':
              if (index > 0) await _moveConnection(connections, index, -1);
            case 'down':
              if (index < connections.length - 1) {
                await _moveConnection(connections, index, 1);
              }
            case 'rename':
              await _renameConnection(entry);
            case 'disconnect':
              _reset();
              await _cubit.disconnect(entry.id);
          }
        },
        itemBuilder: (context) => [
          if (!entry.isPrimary)
            PopupMenuItem(value: 'primary', child: Text(l.ai_setPrimary)),
          if (index > 0) PopupMenuItem(value: 'up', child: Text(l.ai_moveUp)),
          if (index < connections.length - 1)
            PopupMenuItem(value: 'down', child: Text(l.ai_moveDown)),
          PopupMenuItem(value: 'rename', child: Text(l.ai_renameConnection)),
          PopupMenuItem(value: 'disconnect', child: Text(l.ai_disconnect)),
        ],
      ),
    );
  }

  Future<void> _moveConnection(
    List<AiConnection> connections,
    int index,
    int offset,
  ) async {
    final ids = connections.map((item) => item.id).toList();
    final target = index + offset;
    final held = ids[index];
    ids[index] = ids[target];
    ids[target] = held;
    await _cubit.reorder(ids);
  }

  Future<void> _renameConnection(AiConnection entry) async {
    final WidgetVars(:l) = WidgetVars.of(context);
    final controller = TextEditingController(text: entry.label);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.ai_renameConnection),
        content: TextField(controller: controller, maxLength: 80),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(l.ai_save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && mounted) await _cubit.rename(entry.id, result);
  }

  List<Widget> _catalogHeader(
    AiProvider provider,
    AiCatalog catalog,
    OnlineAiState state,
  ) {
    final WidgetVars(:l, :t) = WidgetVars.of(context);
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(provider.label, style: t.titleLarge),
        Text(provider.host, style: t.bodySmall),
      ],
    );
    return [
      if (state.checkId != null && !state.busy && state.failure == null)
        ConnectedFrame(key: ValueKey(state.checkId), child: heading)
      else
        heading,
      Wrap(
        children: [
          TextButton.icon(
            onPressed: state.busy ? null : _reset,
            icon: const Icon(Icons.key),
            label: Text(l.ai_replace),
          ),
          TextButton.icon(
            onPressed: state.busy
                ? null
                : () => _cubit.load(provider, refresh: true),
            icon: const Icon(Icons.refresh),
            label: Text(l.ai_refresh),
          ),
        ],
      ),
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(l.ai_remember),
        subtitle: Text(l.ai_safety),
        value: _remember,
        onChanged: state.busy
            ? null
            : (value) => setState(() => _remember = value),
      ),
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(l.ai_makePrimary),
        value: _makePrimary,
        onChanged: state.busy
            ? null
            : (value) => setState(() => _makePrimary = value),
      ),
      const SizedBox(height: 12),
      Text(
        _previous != null && catalog.find(_previous) == null
            ? l.ai_missing
            : l.ai_pick,
        style: t.titleSmall,
      ),
      if (catalog.incomplete) Text(l.ai_incomplete, style: t.bodySmall),
      const SizedBox(height: 12),
      TextField(
        key: const ValueKey('model-search'),
        decoration: InputDecoration(
          labelText: l.ai_search,
          prefixIcon: const Icon(Icons.search),
          border: const OutlineInputBorder(),
        ),
        onChanged: (value) =>
            setState(() => _query = value.trim().toLowerCase()),
      ),
    ];
  }

  Widget _modelTile(AiModel m, bool busy) {
    final WidgetVars(:l, :c) = WidgetVars.of(context);
    return ListTile(
      selected: m == _selected,
      selectedTileColor: c.secondaryContainer,
      selectedColor: c.onSecondaryContainer,
      title: Text(m.id),
      subtitle: Text(
        [
          ?m.label,
          if (!m.text) l.ai_unknown,
          if (m.id == _previous)
            l.ai_previous
          else if (m == _suggestion)
            l.ai_recommended,
          if (m.json) 'JSON',
          if (m.limit != null) l.ai_tokens(m.limit!),
        ].join(' · '),
      ),
      trailing: Icon(
        m == _selected
            ? Icons.radio_button_checked
            : Icons.radio_button_unchecked,
      ),
      onTap: busy ? null : () => setState(() => _selected = m),
    );
  }
}
