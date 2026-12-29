import 'dart:async';

import 'package:bahasa/l10n/app_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'euy_audio.dart';
import 'voice_jobs.dart';
import 'voice_model.dart';

String _size(int bytes) => bytes >= 1000000
    ? '${(bytes / 1000000).toStringAsFixed(1)} MB'
    : '${(bytes / 1000).ceil()} kB';
String _label(VoiceModel m) =>
    '${const {'kitten': 'KittenTTS Nano', 'piper': 'Piper', 'kokoro': 'Kokoro-82M'}[m.family]} · ${m.locales.join(', ')}';

Future<bool> _confirm(
  BuildContext context,
  String title,
  String body,
  String action, {
  String? dismiss,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(dismiss ?? AppLocalizations.of(ctx)!.voiceCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

void _error(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
final _jobs = VoiceJobs.instance;

class VoicePrompts extends StatefulWidget {
  final GoRouter router;
  final Widget child;
  const VoicePrompts({super.key, required this.router, required this.child});
  @override
  State<VoicePrompts> createState() => _VoicePromptsState();
}

class _VoicePromptsState extends State<VoicePrompts> {
  bool showing = false;
  Future<void> _drain() async {
    if (showing || _jobs.prompts.isEmpty) return;
    showing = true;
    try {
      await WidgetsBinding.instance.endOfFrame;
      while (mounted && _jobs.prompts.isNotEmpty) {
        final ctx = widget
            .router
            .routerDelegate
            .navigatorKey
            .currentState
            ?.overlay
            ?.context;
        if (ctx == null || !ctx.mounted) return;
        final job = _jobs.prompts.removeAt(0);
        final m = job.model!;
        if (!_jobs.catalog.cache.containsKey(m.key) ||
            _jobs.pendingRemoval(m)) {
          continue;
        }
        final l = AppLocalizations.of(ctx)!;
        if (await _confirm(
          ctx,
          l.voiceFinished,
          '${job.title}\n${_label(m)}\n\n${l.voiceCache}',
          '${l.voiceDelete} (${_size(m.installed)})',
          dismiss: l.voiceKeep,
        )) {
          try {
            await _jobs.remove(m);
          } catch (_) {
            if (ctx.mounted) _error(ctx, l.voiceError);
          }
        }
      }
    } finally {
      showing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    unawaited(_drain());
    return BlocListener<VoiceJobs, int>(
      bloc: _jobs,
      listener: (_, _) => _drain(),
      child: widget.child,
    );
  }
}

class VoiceSelection extends StatelessWidget {
  final String? language;
  const VoiceSelection({super.key, this.language});
  @override
  Widget build(BuildContext context) => BlocBuilder<VoiceJobs, int>(
    bloc: _jobs,
    builder: (context, _) {
      final l = AppLocalizations.of(context)!;
      final model = language == null
          ? null
          : pickVoice(_jobs.catalog.models, language!, _jobs.mode);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InputDecorator(
              decoration: InputDecoration(
                labelText: l.voiceTitle,
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.record_voice_over_outlined),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<VoiceMode>(
                  isExpanded: true,
                  isDense: true,
                  value: _jobs.mode,
                  items: [
                    for (final v in VoiceMode.values)
                      DropdownMenuItem(
                        value: v,
                        child: Text(
                          [l.voiceAuto, l.voiceNatural, l.voiceDevice][v.index],
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) _jobs.select(v);
                  },
                ),
              ),
            ),
            if (language != null) ...[
              const SizedBox(height: 6),
              Text(
                model == null
                    ? '$language · ${l.voiceOs}'
                    : '${_label(model)}\n${l.voiceDownload} ${_size(_jobs.catalog.cache.containsKey(model.key) ? 0 : model.size)} · ${l.voiceStorage} ${_size(model.installed)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      );
    },
  );
}

class VoiceSettingsTile extends StatelessWidget {
  const VoiceSettingsTile({super.key});
  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.record_voice_over_outlined),
    title: Text(AppLocalizations.of(context)!.voiceTitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const _VoiceSettings())),
  );
}

class _VoiceSettings extends StatelessWidget {
  const _VoiceSettings();
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.voiceTitle)),
      body: SafeArea(
        child: BlocBuilder<VoiceJobs, int>(
          bloc: _jobs,
          builder: (context, _) {
            final catalog = _jobs.catalog;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const VoiceSelection(),
                Text(l.voiceCache),
                const Divider(height: 32),
                if (catalog.cache.isEmpty) Text(l.voiceEmpty),
                for (final m in catalog.models)
                  if (catalog.cache[m.key] case final date?)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_label(m)} · ${_size(m.installed)}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              'v${m.json['version']} · ${m.license}\n${l.voiceLast} ${MaterialLocalizations.of(context).formatShortDate(date.toLocal())}',
                            ),
                            SelectableText(
                              m.attribution,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (_jobs.pendingRemoval(m))
                              Text(l.voiceDelayed)
                            else
                              TextButton.icon(
                                icon: const Icon(Icons.delete_outline),
                                label: Text(l.voiceDelete),
                                onPressed: () async {
                                  if (await _confirm(
                                    context,
                                    _label(m),
                                    l.voiceCache,
                                    l.voiceDelete,
                                  )) {
                                    try {
                                      await _jobs.remove(m);
                                    } catch (_) {
                                      if (context.mounted) {
                                        _error(context, l.voiceError);
                                      }
                                    }
                                  }
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class DeckAudioPanel extends StatefulWidget {
  final String id, language;
  const DeckAudioPanel({super.key, required this.id, required this.language});
  @override
  State<DeckAudioPanel> createState() => _DeckAudioPanelState();
}

class _DeckAudioPanelState extends State<DeckAudioPanel> {
  late Future<ClipStats> stats = _jobs.stats(widget.id);
  bool saving = false;
  bool processing = false;

  @override
  void initState() {
    super.initState();
    processing = _jobs.jobs[widget.id]?.busy ?? false;
  }

  @override
  void didUpdateWidget(covariant DeckAudioPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      stats = _jobs.stats(widget.id);
      processing = _jobs.jobs[widget.id]?.busy ?? false;
    }
  }

  Future<void> _export() async {
    final l = AppLocalizations.of(context)!;
    setState(() => saving = true);
    try {
      var audio = true;
      while (mounted) {
        try {
          final (bytes, count) = await exportDeck(widget.id, audio: audio);
          if (!mounted) return;
          if (await _confirm(
            context,
            l.voiceExport,
            '${l.voiceClips} $count · ${_size(bytes.length)}',
            l.voiceSave,
          )) {
            await FilePicker.saveFile(
              fileName: 'basa-${widget.id}.euy',
              bytes: bytes,
            );
          }
          return;
        } on TooLarge {
          if (!mounted) return;
          if (!audio) {
            _error(context, l.voiceTooLarge);
            return;
          }
          if (!await _confirm(
            context,
            l.voiceExport,
            l.voiceOversize,
            l.voiceTextOnly,
          )) {
            return;
          }
          audio = false;
        }
      }
    } catch (_) {
      if (mounted) _error(context, l.voiceError);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<VoiceJobs, int>(
    bloc: _jobs,
    listener: (_, _) {
      final busy = _jobs.jobs[widget.id]?.busy ?? false;
      if (processing && !busy) stats = _jobs.stats(widget.id);
      processing = busy;
    },
    builder: (context, _) {
      final j = _jobs.jobs[widget.id];
      final l = AppLocalizations.of(context)!;
      final busy = j?.busy ?? false;
      final m = pickVoice(_jobs.catalog.models, widget.language, _jobs.mode);
      final status = switch (j?.stage) {
        VoiceStage.downloading =>
          '${l.voiceDownloading} ${(j!.download * 100).round()}%',
        VoiceStage.rendering => l.voiceRendering,
        VoiceStage.queued => l.voiceQueued,
        VoiceStage.paused => l.voicePaused,
        VoiceStage.failed => l.voiceFailed,
        VoiceStage.full => l.voiceFull,
        _ => '',
      };
      return FutureBuilder<ClipStats>(
        future: stats,
        builder: (ctx, result) {
          final data = result.data;
          final total = busy ? j!.total : data?.total ?? 0;
          final ready = busy ? j!.ready : data?.ready ?? 0;
          final failed = j?.failed ?? 0;
          final done = total > 0 && total == ready;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.voiceTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  _AudioStatus(
                    label: status.isNotEmpty
                        ? status
                        : done
                        ? l.voiceComplete
                        : m == null
                        ? l.voiceDevice
                        : l.voicePrepare,
                    phase: busy || status.isNotEmpty
                        ? j?.stage
                        : done
                        ? VoiceStage.complete
                        : m == null
                        ? VoiceStage.device
                        : null,
                  ),
                  if (busy || saving)
                    LinearProgressIndicator(
                      value: j?.stage == VoiceStage.rendering && total > 0
                          ? ready / total
                          : MediaQuery.disableAnimationsOf(context)
                          ? 0
                          : null,
                    ),
                  if (total > 0)
                    Text(
                      '${l.voiceReady} $ready/$total · ${l.voiceErrors} $failed · ${l.voiceRemaining} ${(total - ready - failed).clamp(0, total)}${busy ? '' : ' · ${_size(data!.bytes)}'}',
                    ),
                  if (!busy && !done)
                    Text(
                      m == null
                          ? l.voiceOs
                          : '${_label(m)} · ${l.voiceDownload} ${_size(_jobs.catalog.cache.containsKey(m.key) ? 0 : m.size)}\n${l.voiceOffline}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (busy)
                        TextButton.icon(
                          onPressed: j!.cancelled
                              ? null
                              : () => _jobs.cancel(j),
                          icon: const Icon(Icons.pause),
                          label: Text(l.voicePause),
                        )
                      else if (!done && m != null)
                        TextButton.icon(
                          onPressed: saving
                              ? null
                              : () => _jobs.enqueue(widget.id),
                          icon: const Icon(Icons.volume_up_outlined),
                          label: Text(
                            ready > 0 || j?.stage == VoiceStage.paused
                                ? l.voiceResume
                                : l.voicePrepare,
                          ),
                        ),
                      TextButton.icon(
                        onPressed: saving || busy ? null : _export,
                        icon: const Icon(Icons.ios_share),
                        label: Text(l.voiceExport),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _AudioStatus extends StatelessWidget {
  const _AudioStatus({required this.label, required this.phase});
  final VoiceStage? phase;
  final String label;
  @override
  Widget build(BuildContext context) {
    final line = Text(
      label,
      key: ValueKey(phase),
      style: Theme.of(context).textTheme.bodyMedium,
    );
    if (MediaQuery.disableAnimationsOf(context)) return line;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeInOut,
      switchOutCurve: Curves.easeInOut,
      layoutBuilder: (current, old) => Stack(
        alignment: Alignment.centerLeft,
        children: [
          for (final w in old) ExcludeSemantics(child: w),
          ?current,
        ],
      ),
      child: line,
    );
  }
}
