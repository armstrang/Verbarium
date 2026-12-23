/// The progress store: one JSON document, kept in memory and written to the app's own files folder
/// (`files/store/state.json`) a moment after each change. It is written to a temporary file first and then
/// renamed, so a crash never leaves half a file.
///
/// Keys (never rename one: learners' progress depends on them):
///   v      schema version (2: seven titles; a version 1 file is moved up once when it is opened, see [Store.migrate])
///   set    settings {banner, lang, perDay, music, musicVol, sfx, theme, avatar, calm, onb, exam (yyyymmdd), …}
///   mem    {word id: [stability days, due ms, reps, lapses, last ms, last answer clean 0/1, difficulty 1–10]}
///          (FSRS since v0.7; a list without the difficulty is read from its lapses, see Mem.from)
///   log    {yyyymmdd: [new words, reviews, right, wrong]}
///   rank   0 Peasant, 1 Squire, 2 Knight, 3 Baron, 4 Count, 5 Duke, 6 King
///   ev     chronicle entries [{t, k, r, a, b}]
///   win    the last review answers on ranks already held (1 right, 0 wrong)
///   shaky  ms since when the title wavers (0 = steady)
///   cool   ms until the next coronation trial is allowed
///   stage  0..2: stage I, II, III inside the rank · subcool: ms until the next sub-boss fight
///   ease, ret   the learner's own memory growth factor and the answers it is tuned from
///   er     {word id: last kind of slip}  ·  placed  1 after placement
///   game   everything of the game layer (engine/game.dart): xp, gear, quests, feats, figures
///   law    Hukum Negeri (engine/law_engine.dart): {decree id: memory as in mem, 'id#facet': the memory of one facet
///          (form, recognise, build, notice; missing in saves before them = the decree's own), '@' + tier: 1 once its
///          hearing is won}
///   guild  Guild (engine/guild_engine.dart, optional): {'u': {unitId: memory as in mem}, '@': {wing:tier count},
///          'ex': [exam records], 'doneDay': {yyyymmdd: count}}
///   realms {de, es, fr, pt: one kingdom of another language each, with the same keys again (mem, log, rank, ev,
///          game, …) but without set: the settings are shared}. English (Aldmere) keeps the top-level keys.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'save_validation.dart';

abstract class Backend {
  String? load();
  void save(String text);
}

class MemoryBackend implements Backend {
  String? text;
  MemoryBackend([this.text]);
  @override
  String? load() => text;
  @override
  void save(String t) => text = t;
}

class FileBackend implements Backend {
  final Directory dir;
  FileBackend(this.dir);
  File get _file => File('${dir.path}/state.json');

  File get _backup => File('${_file.path}.bak');

  String? _read(File file) {
    if (!file.existsSync()) return null;
    try {
      final text = utf8.decode(file.readAsBytesSync());
      if (Store._decode(text) != null) return text;
    } on FormatException {
      // Invalid UTF-8, handled like a truncated JSON document.
    }
    file.renameSync('${file.path}.invalid-${DateTime.now().microsecondsSinceEpoch}');
    return null;
  }

  @override
  String? load() {
    try {
      return _read(_file) ?? _read(_backup);
    } on FileSystemException {
      // A transient read failure must not silently start a new game.
      final fallback = _read(_backup);
      if (fallback == null) rethrow;
      return fallback;
    }
  }

  @override
  void save(String text, {bool erase = false}) {
    dir.createSync(recursive: true);
    final tmp = File('${_file.path}.tmp')..writeAsStringSync(text, flush: true);
    // Rotate only a verified primary. If startup recovered from .bak it stays intact.
    final previous = _read(_file);
    // If only .bak survived, first restore the old primary so a failed reset
    // cannot replace the sole durable copy of the original progress.
    if (erase && previous == null) {
      final fallback = _read(_backup);
      if (fallback != null) {
        final recovery = File('${_file.path}.recover')..writeAsStringSync(fallback, flush: true);
        recovery.renameSync(_file.path);
      }
    }
    if (previous != null || erase) {
      final copy = File('${_backup.path}.tmp');
      copy.writeAsStringSync(erase ? text : previous!, flush: true);
      copy.renameSync(_backup.path);
    }
    tmp.renameSync(_file.path);
  }
}

class Store {
  static const schema = 2;
  final Backend backend;
  Map<String, dynamic> data = {};
  Timer? _timer;
  final saveFailed = ValueNotifier(false);

  /// set for the store of one kingdom: its keys live inside the parent's `realms`, and it saves through the parent
  final Store? _parent;

  Store._child(Store parent, this.data) : backend = parent.backend, _parent = parent;

  /// the store of one of the other kingdoms (not Aldmere, the English one)
  bool get isRealm => _parent != null;

  /// the store of the kingdom of [code] ('de', 'es', 'fr', 'pt'), kept under `realms`
  Store realm(String code) {
    final all = map('realms');
    final m = all[code];
    final d = m is Map<String, dynamic> ? m : <String, dynamic>{'v': schema};
    all[code] = d;
    return Store._child(this, d);
  }

  Store(this.backend) : _parent = null {
    final text = backend.load();
    data = (text == null ? null : _decode(text)) ?? {'v': schema};
  }

  static Map<String, dynamic>? _decode(String text, {bool backup = false}) {
    try {
      final doc = json.decode(text);
      if (doc is! Map<String, dynamic>) return null;
      final wrapped = doc.containsKey('verbarium');
      if (wrapped && (!backup || doc['verbarium'] != 1)) return null;
      final d = wrapped ? doc['store'] : doc;
      if (d is! Map<String, dynamic> || !validKingdom(d, schema)) return null;
      if (backup && (!d.containsKey('v') || !['set', 'mem', 'realms', 'guild'].any(d.containsKey))) return null;
      if (!d.keys.any(const {'v', 'set', 'mem', 'rank', 'realms', 'game', 'log', 'guild'}.contains)) return null;
      final realms = d['realms'];
      if (d.containsKey('realms')) {
        if (realms is! Map<String, dynamic>) return null;
        for (final r in realms.values) {
          if (r is! Map<String, dynamic> || !validKingdom(r, schema) || r.containsKey('realms')) return null;
          if (r.containsKey('v')) migrate(r);
        }
      }
      migrate(d);
      return d;
    } on FormatException {
      return null;
    }
  }

  /// Version 1 had six titles (Peasant … King, Squire = B1). Version 2 has seven, one per CEFR level, with the Count
  /// between Baron and Duke: every title held moves up one so that it keeps its CEFR level (a B1 Squire is now a
  /// B1 Knight). The chronicle follows; jobs keep their tier, and a job for the Count is put in for anyone who had
  /// gone past the Baron, on the side of their own line.
  static void migrate(Map<String, dynamic> data) {
    final v = (data['v'] as num?)?.toInt() ?? 1;
    if (v >= 2) return;
    int up(Object? r) {
      final n = (r as num?)?.toInt() ?? 0;
      return n >= 1 ? n + 1 : n;
    }

    if (data['rank'] is num) data['rank'] = up(data['rank']);
    final ev = data['ev'];
    if (ev is List) {
      for (final e in ev) {
        if (e is! Map || e['r'] is! num) continue;
        final r = (e['r'] as num).toInt();
        // a job event carries the job's tier, which only moves from the Duke up; the rest carry a title
        e['r'] = e['k'] == 'job' ? (r >= 4 ? r + 1 : r) : up(r);
      }
    }
    final g = data['game'];
    if (g is Map) {
      final jobs = g['jobs'];
      if (jobs is List && jobs.length > 4) jobs.insert(4, _countOf[jobs[3]] ?? 'justicar');
      final hid = g['hid'];
      if (hid is Map) {
        final moved = <String, dynamic>{
          for (final e in hid.entries)
            (int.tryParse('${e.key}') ?? 0) >= 4 ? '${int.parse('${e.key}') + 1}' : '${e.key}': e.value,
        };
        hid
          ..clear()
          ..addAll(moved);
      }
    }
    data['v'] = 2;
  }

  /// the Count's job that keeps to the line of a Baron's job
  static const _countOf = {
    'blademaster': 'justicar',
    'paladin': 'justicar',
    'spellblade': 'justicar',
    'marksman': 'pathfinder',
    'nightblade': 'pathfinder',
    'trickster': 'pathfinder',
    'wizard': 'loremaster',
    'bishop': 'loremaster',
    'enchanter': 'loremaster',
    'warden': 'bulwark',
    'mystic': 'bulwark',
    'runekeeper': 'bulwark',
  };

  /// answers given in the home-screen widget, by day (`set.wd`, shared by every kingdom)
  Map widgetDays() {
    if (_parent != null) return _parent.widgetDays();
    final s = data['set'];
    final d = s is Map ? s['wd'] : null;
    return d is Map ? d : const {};
  }

  /// the day logs of every kingdom, Aldmere's first: one streak is kept across all of them
  List<Map> allLogs() {
    if (_parent != null) return _parent.allLogs();
    final realms = data['realms'];
    return [
      if (data['log'] is Map) data['log'] as Map,
      if (realms is Map)
        for (final r in realms.values)
          if (r is Map && r['log'] is Map) r['log'] as Map,
    ];
  }

  /// guild daily completion counts (`guild.doneDay`) across every kingdom, Aldmere's first
  List<Map> allGuildDays() {
    if (_parent != null) return _parent.allGuildDays();
    final realms = data['realms'];
    Map? doneOf(Object? node) {
      if (node is! Map) return null;
      final g = node['guild'];
      if (g is! Map) return null;
      final d = g['doneDay'];
      return d is Map ? d : null;
    }

    final en = doneOf(data);
    return [
      if (en != null) en,
      if (realms is Map)
        for (final r in realms.values)
          if (doneOf(r) case final d?) d,
    ];
  }

  Map<String, dynamic> map(String key) {
    // every kingdom shares the settings
    if (key == 'set' && _parent != null) return _parent.map('set');
    final v = data[key];
    if (v is Map<String, dynamic>) return v;
    final m = <String, dynamic>{};
    data[key] = m;
    return m;
  }

  List<dynamic> list(String key) {
    final v = data[key];
    if (v is List) return v;
    final l = <dynamic>[];
    data[key] = l;
    return l;
  }

  int integer(String key, [int fallback = 0]) {
    final v = data[key];
    return v is num ? v.toInt() : fallback;
  }

  void set(String key, Object? value) {
    data[key] = value;
    touch();
  }

  /// write soon (changes of one moment go out together)
  void touch() {
    if (_parent != null) return _parent.touch();
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 400), flush);
  }

  /// the whole save as one text, to be kept somewhere else (Pengaturan → Cadangan); the keys are the store's own
  String backupText(DateTime when) =>
      const JsonEncoder.withIndent(' ').convert({'verbarium': 1, 'saved': when.toIso8601String(), 'store': data});

  /// a save read back from a backup (or a bare state.json); null when the text is not one, or comes from a newer
  /// Verbarium than this one
  static Map<String, dynamic>? fromBackup(String text) => _decode(text, backup: true);

  /// Commit before changing the active save. Failed imports leave pending edits intact.
  bool replace(Map<String, dynamic> d, {bool erase = false}) {
    assert(_parent == null);
    try {
      final text = json.encode(d);
      if (_decode(text) == null) return false;
      final b = backend;
      if (erase && b is FileBackend) {
        b.save(text, erase: true);
      } else {
        b.save(text);
      }
    } catch (_) {
      return false;
    }
    _timer?.cancel();
    _timer = null;
    data = d;
    saveFailed.value = false;
    return true;
  }

  bool flush() {
    if (_parent != null) return _parent.flush();
    _timer?.cancel();
    _timer = null;
    try {
      backend.save(json.encode(data));
      saveFailed.value = false;
      return true;
    } catch (_) {
      saveFailed.value = true;
      return false;
    }
  }
}
