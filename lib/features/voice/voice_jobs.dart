import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bahasa/core/utils/deck_db_loader.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clips.dart';
import 'voice_catalog.dart';
import 'voice_model.dart';
import 'synthesis.dart';

bool get supportsVoice => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

enum VoiceStage {
  queued,
  downloading,
  rendering,
  paused,
  failed,
  complete,
  device,
  full,
}

typedef ClipStats = ({int ready, int total, int bytes});

class VoiceJob {
  String title = '';
  final String id;
  final VoiceMode mode;
  VoiceStage stage = VoiceStage.queued;
  int total = 0, ready = 0, failed = 0;
  double download = 0;
  bool cancelled = false;
  VoiceModel? model;
  VoiceJob(this.id, this.mode);
  bool get busy => [
    VoiceStage.queued,
    VoiceStage.downloading,
    VoiceStage.rendering,
  ].contains(stage);
}

class VoiceJobs extends Cubit<int> {
  VoiceJobs._() : super(0);
  static final instance = VoiceJobs._();
  final catalog = VoiceCatalog();
  final jobs = <String, VoiceJob>{};
  final prompts = <VoiceJob>[];
  final _deferred = <String, VoiceModel>{};
  VoiceMode mode = VoiceMode.automatic;
  Future<void> _tail = Future.value();
  VoiceJob? _active;
  bool _reset = false;
  final _recorded = <VoiceJob, Future<void>>{};
  Future<void> _record(VoiceJob job) {
    final previous = _recorded[job] ?? Future<void>.value();
    return _recorded[job] = previous.then((_) => _save(job)).catchError((_) {});
  }

  late final Future<void> initialized = _init();
  void _update() => emit(state + 1);
  bool pendingRemoval(VoiceModel m) => _deferred.containsKey(m.key);
  Future<ClipStats> stats(String id) async {
    final clips = await Clips.open(id);
    final db = await const DeckDbLoader().openDeckDatabase(id);
    try {
      final rows = db.select('SELECT audioPath FROM cards');
      var bytes = 0, ready = 0;
      for (final row in rows) {
        final f = await clips.ready(row['audioPath']);
        if (f != null) {
          bytes += await f.length();
          ready++;
        }
      }
      return (ready: ready, total: rows.length, bytes: bytes);
    } finally {
      db.close();
    }
  }

  Future<void> _clean() async {
    final root = Directory('${catalog.root.path}/deck_audio');
    if (!await root.exists()) return;
    await for (final dir in root.list(followLinks: false)) {
      if (dir is! Directory) continue;
      final id = dir.uri.pathSegments.where((s) => s.isNotEmpty).last;
      try {
        if (await deckInfo(id) == null) {
          await dir.delete(recursive: true);
          continue;
        }
        final db = await const DeckDbLoader().openDeckDatabase(id);
        try {
          final names = db
              .select('SELECT audioPath FROM cards WHERE audioPath IS NOT NULL')
              .map((row) => row['audioPath'])
              .whereType<String>()
              .toSet();
          await (await Clips.open(id)).clean(names);
        } finally {
          db.close();
        }
      } catch (_) {
        // Leave an unreadable deck untouched and continue cleaning others.
      }
    }
  }

  Future<void> _init() async {
    if (!supportsVoice) return;
    try {
      final pref = await SharedPreferences.getInstance();
      mode = VoiceMode.values.firstWhere(
        (v) => v.name == pref.getString('voiceMode'),
        orElse: () => mode,
      );
      await catalog.init();
      await _clean();
      _update();
      await for (final f in catalog.root.list(followLinks: false)) {
        if (f is! File || !f.path.endsWith('.job')) continue;
        try {
          final row = jsonDecode(await f.readAsString());
          final job = VoiceJob(row['id'], VoiceMode.values.byName(row['mode']));
          if (await deckInfo(job.id) == null) {
            await f.delete();
            continue;
          }
          jobs[job.id] = job;
          if (row['running'] == true) {
            _queue(job);
          } else {
            job.stage = VoiceStage.paused;
          }
        } catch (_) {
          await f.delete();
        }
      }
      _update();
      try {
        await catalog.refresh();
        _update();
      } catch (_) {
        // A failed refresh must not block the bundled catalog.
      }
    } catch (_) {
      _update();
    }
  }

  Future<void> select(VoiceMode v) async {
    mode = v;
    _update();
    await (await SharedPreferences.getInstance()).setString(
      'voiceMode',
      v.name,
    );
  }

  Future<void> enqueue(String id) async {
    if (!supportsVoice || _reset) return;
    DeckDbLoader.validateId(id);
    await initialized;
    if (_reset || jobs[id]?.busy == true || catalog.models.isEmpty) return;
    final job = jobs[id] = VoiceJob(id, mode);
    _queue(job);
  }

  File _marker(String id) => File('${catalog.root.path}/$id.job');
  Future<void> _save(VoiceJob job) async {
    final file = _marker(job.id);
    final tmp = File('${file.path}.part');
    await tmp.writeAsString(
      jsonEncode({
        'id': job.id,
        'mode': job.mode.name,
        'running': job.busy && !job.cancelled,
      }),
      flush: true,
    );
    await tmp.rename(file.path);
  }

  void _queue(VoiceJob job) {
    _update();
    final recorded = _record(job);
    _tail = _tail.then((_) async {
      await recorded;
      if (jobs[job.id] != job) {
        _recorded.remove(job);
        return;
      }
      _active = job;
      try {
        if (!job.cancelled) await _render(job);
      } catch (_) {
        job.stage = VoiceStage.failed;
      } finally {
        if (job.cancelled) job.stage = VoiceStage.paused;
        try {
          if (job.stage == VoiceStage.complete ||
              job.stage == VoiceStage.device) {
            await _recorded[job];
            if (await _marker(job.id).exists()) await _marker(job.id).delete();
          } else {
            await _record(job);
          }
          for (final m in _deferred.values.toList()) {
            await remove(m);
          }
        } catch (_) {
          // Deferred cleanup can be retried without losing the job result.
        }
        _recorded.remove(job);
        _active = null;
        _update();
      }
    });
  }

  void cancel(VoiceJob j) {
    j.cancelled = true;
    if (_active == j) {
      catalog.cancel();
    } else {
      j.stage = VoiceStage.paused;
    }
    if (_recorded.containsKey(j)) unawaited(_record(j));
    _update();
  }

  Future<bool> _valid(File file) async {
    try {
      return await audioBridge.invokeMethod<bool>('validate', {
            'path': file.path,
          }) ==
          true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _render(VoiceJob job) async {
    final deck = await deckInfo(job.id);
    if (deck == null) {
      job.stage = VoiceStage.device;
      return;
    }
    if (job.cancelled) return;
    job.title = deck['name'];
    final lang = deck['language'] as String;
    var model = pickVoice(catalog.models, lang, job.mode);
    if (model == null) {
      job.stage = VoiceStage.device;
      return;
    }
    final db = await const DeckDbLoader().openDeckDatabase(job.id);
    final worker = Synthesis();
    try {
      final clips = await Clips.open(job.id);
      final rows = db.select('SELECT idCard,translation,audioPath FROM cards');
      job.total = rows.length;
      final missing = <(String, String)>[];
      final keep = <String>{};
      for (final row in rows) {
        if (job.cancelled) return;
        final name = row['audioPath'];
        final file = await clips.ready(name);
        if (file != null && await _valid(file)) {
          keep.add(name as String);
          job.ready++;
        } else {
          missing.add((row['idCard'] as String, row['translation'] as String));
        }
      }
      await clips.clean(keep);
      if (missing.isEmpty) {
        job.stage = VoiceStage.complete;
        return;
      }
      if (job.cancelled) return;
      final space = await audioBridge.invokeMethod<int>('space', {
        'path': catalog.root.path,
      });
      final need =
          (catalog.cache.containsKey(model.key)
              ? 0
              : model.size + 2 * model.installed) +
          16000000 +
          missing.length * maxClipBytes;
      if (space != null && space < need) {
        job.stage = VoiceStage.full;
        return;
      }
      job.stage = VoiceStage.downloading;
      job.model = model;
      _update();
      Directory folder;
      try {
        folder = await catalog.install(model, () => job.cancelled, (d) {
          if (d - job.download >= .01) {
            job.download = d;
            _update();
          }
        });
      } catch (_) {
        if (job.cancelled) return;
        final alt = pickVoice(
          catalog.models
              .where((m) => catalog.cache.containsKey(m.key))
              .toList(),
          lang,
          job.mode,
        );
        if (alt == null || alt.key == model.key) rethrow;
        job.model = model = alt;
        folder = await catalog.install(alt, () => job.cancelled, (_) {});
      }
      if (job.cancelled) return;
      job.stage = VoiceStage.rendering;
      _update();
      try {
        await worker.start(model, folder.path);
      } catch (_) {
        await catalog.remove(model);
        rethrow;
      }
      for (final (id, text) in missing) {
        if (job.cancelled) return;
        try {
          final (pcm, rate) = await worker.speak(text);
          if (job.cancelled) return;
          final name = await clips.put(
            jsonEncode([id, text, lang, model.key, model.speaker]),
            model.attribution,
            pcm: pcm,
            rate: rate,
          );
          db.execute(
            'UPDATE cards SET audioPath=? WHERE idCard=? AND translation=?',
            [name, id, text],
          );
          if (db.updatedRows != 1) throw const FormatException();
          job.ready++;
        } on TimeoutException {
          job.failed++;
          rethrow;
        } catch (_) {
          job.failed++;
        }
        _update();
      }
      job.stage = job.failed == 0 ? VoiceStage.complete : VoiceStage.failed;
    } finally {
      db.close();
      await worker.close();
    }
    if (!job.cancelled && job.stage == VoiceStage.complete) prompts.add(job);
  }

  Future<void> remove(VoiceModel m) async {
    if (jobs.values.any(
      (j) => j.busy && (j.model == null || j.model!.key == m.key),
    )) {
      _deferred[m.key] = m;
    } else {
      await catalog.remove(m);
      _deferred.remove(m.key);
    }
    _update();
  }

  Future<void> discard(String id) async {
    if (!supportsVoice) return;
    await initialized;
    final job = jobs.remove(id);
    if (job != null) {
      cancel(job);
      await _recorded[job];
      while (_active == job) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
    prompts.removeWhere((j) => j.id == id);
    if (catalog.models.isNotEmpty && await _marker(id).exists()) {
      await _marker(id).delete();
    }
    await deleteClips(id);
    _update();
  }

  Future<void> reset() => restore(() async {});
  Future<void> restore(Future<void> Function() write) async {
    if (!supportsVoice) return write();
    _reset = true;
    try {
      await initialized;
      for (final j in jobs.values) {
        if (j.busy) cancel(j);
      }
      await _tail;
      await write();
      jobs.clear();
      prompts.clear();
      _deferred.clear();
      catalog.cache.clear();
      final root = await voiceRoot();
      await for (final f in root.list(followLinks: false)) {
        if (!f.path.endsWith('/catalog.json')) await f.delete(recursive: true);
      }
      await select(VoiceMode.automatic);
    } finally {
      _reset = false;
    }
  }
}
