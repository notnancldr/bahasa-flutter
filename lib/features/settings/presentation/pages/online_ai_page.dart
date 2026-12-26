import 'package:bahasa/core/utils/widget_var.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/online_ai_repository.dart';
import '../../settings_dependencies.dart';
import '../bloc/online_ai_cubit.dart';

/// Shared by onboarding and settings. Only a successful save returns true.
class OnlineAiPage extends StatefulWidget {
  const OnlineAiPage({super.key, required this.repository});
  final OnlineAiRepository repository;

  static Future<bool> open(
    BuildContext context,
    OnlineAiRepository repository,
  ) async {
    if (!SettingsDependencies.supportsOnlineAi) return false;
    return await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => OnlineAiPage(repository: repository),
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
  AiProvider? _provider, _manual;
  AiModel? _selected, _suggestion;
  String? _previous;
  String _query = '';
  bool _remember = false;

  @override
  void dispose() {
    _key.clear();
    _key.dispose();
    _cubit.close();
    super.dispose();
  }

  void _reset() {
    _key.clear();
    _provider = _manual = null;
    _previous = null;
    _remember = false;
    _selected = _suggestion = null;
    _query = '';
    _cubit.discard();
  }

  void _openSaved(AiConnection connection) {
    _reset();
    _provider = connection.provider;
    _previous = connection.model.id;
    _remember = connection.remember;
    _cubit.load(connection.provider);
  }

  void _onChange(BuildContext context, OnlineAiState state) {
    if (state.saved) {
      Navigator.pop(context, true);
      return;
    }
    if (state.busy) return;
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
                    if (state.busy) const LinearProgressIndicator(),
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
                                    : () => _cubit.save(_selected!, _remember),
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
    final conflict =
        provider != null &&
        _key.text.trim().isNotEmpty &&
        !provider.accepts(_key.text.trim());
    return [
      for (final entry in widget.repository.connections)
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: state.busy ? null : () => _openSaved(entry),
          leading: Icon(
            entry == widget.repository.active
                ? Icons.check_circle
                : Icons.cloud_outlined,
          ),
          title: Text(entry.provider.label),
          subtitle: Text(
            [
              entry.model.id,
              if (entry == widget.repository.active) l.ai_active,
              if (!entry.remember) l.ai_session,
            ].join(' · '),
          ),
          trailing: IconButton(
            tooltip: l.ai_disconnect,
            icon: const Icon(Icons.link_off),
            onPressed: state.busy
                ? null
                : () {
                    _reset();
                    _cubit.disconnect(entry.provider);
                  },
          ),
        ),
      if (widget.repository.connections.isNotEmpty) const Divider(height: 32),
      Text(l.ai_catalogNotice, style: t.bodyMedium),
      const SizedBox(height: 20),
      TextField(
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
                setState(() => _provider = _manual = value);
              },
      ),
      if (conflict)
        Text(l.ai_conflict, style: t.bodySmall?.copyWith(color: c.error)),
      const SizedBox(height: 20),
      FilledButton(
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
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            provider == null
                ? l.ai_button_continue_online
                : '${l.ai_connect(provider.label)}\n${provider.host}',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ];
  }

  List<Widget> _catalogHeader(
    AiProvider provider,
    AiCatalog catalog,
    OnlineAiState state,
  ) {
    final WidgetVars(:l, :t) = WidgetVars.of(context);
    return [
      Text(provider.label, style: t.titleLarge),
      Text(provider.host, style: t.bodySmall),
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
