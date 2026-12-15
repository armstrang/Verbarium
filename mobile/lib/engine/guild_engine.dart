/// Offline FSRS-6 scheduling for Guild wings (`speak`, `listen`, `read`, `write`, `exam`) stored under `store.map('guild')`.
/// Pure Dart (zero Flutter imports): enforces 04:00 study-day rule, once-per-day memory progression, and strict isolation
/// from vocabulary (`mem`), new-word gate, rank trials, and demotion logic.
library;

import 'dart:math';

import '../data/guild_model.dart';
import '../data/store.dart';
import 'fsrs.dart';

class GuildMem {
  double s;
  int due;
  int reps;
  int lapses;
  int last;
  bool clean;
  double d;

  GuildMem(this.s, this.due, this.reps, this.lapses, this.last, this.clean, [this.d = 5]);

  static GuildMem? from(Object? v) {
    if (v is! List || v.length < 6) return null;
    final lapses = (v[3] as num).toInt();
    return GuildMem(
      (v[0] as num).toDouble(),
      (v[1] as num).toInt(),
      (v[2] as num).toInt(),
      lapses,
      (v[4] as num).toInt(),
      v[5] == 1,
      v.length >= 7 ? (v[6] as num).toDouble() : (4.5 + lapses - (v[5] == 1 ? 0.5 : 0)).clamp(1.0, 10.0),
    );
  }

  List<Object> toJson() => [
    double.parse(s.toStringAsFixed(3)),
    due,
    reps,
    lapses,
    last,
    clean ? 1 : 0,
    double.parse(d.toStringAsFixed(2)),
  ];
}

class GuildRating {
  final bool moved;
  final bool becameSolid;
  final int xp;

  const GuildRating({required this.moved, required this.becameSolid, required this.xp});
}

class WingStat {
  final int total;
  final int started;
  final int solid;
  final int due;

  const WingStat({required this.total, required this.started, required this.solid, required this.due});
}

class GuildEngine {
  static const int dayMs = 86400000;
  static const int dayTurnMs = 4 * 3600000;
  static const double solidDays = 7.0;
  static const int maxRank = 6;

  final Store store;
  final GuildBook book;
  final int Function() now;

  GuildEngine(this.store, this.book, {int Function()? clock})
    : now = clock ?? (() => DateTime.now().millisecondsSinceEpoch);

  static String studyDay(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms - dayTurnMs);
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}$m$d';
  }

  static int studyStart(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms - dayTurnMs);
    return DateTime(d.year, d.month, d.day, 4).millisecondsSinceEpoch;
  }

  Map<String, dynamic> get _root => store.map('guild');
  Map<String, dynamic> get _units => (_root['u'] ??= <String, dynamic>{}) as Map<String, dynamic>;
  Map<String, dynamic> get _badges => (_root['@'] ??= <String, dynamic>{}) as Map<String, dynamic>;
  Map<String, dynamic> get _doneDay => (_root['doneDay'] ??= <String, dynamic>{}) as Map<String, dynamic>;
  List<dynamic> get _exams => (_root['ex'] ??= <dynamic>[]) as List<dynamic>;

  /// Opens tiers up to 1 above the active rank held, capped at King (6).
  bool tierOpen(int tier, int rank) => tier <= min(rank + 1, maxRank);

  GuildMem? mem(String unitId) => GuildMem.from(_units[unitId]);

  bool solid(String unitId) {
    final m = mem(unitId);
    return m != null && m.clean && m.s >= solidDays;
  }

  bool isDue(String unitId) {
    final m = mem(unitId);
    if (m == null) return false;
    return m.due < studyStart(now()) + dayMs;
  }

  int get doneToday => (_doneDay[studyDay(now())] as num?)?.toInt() ?? 0;

  void _bumpToday() {
    final k = studyDay(now());
    _doneDay[k] = ((_doneDay[k] as num?)?.toInt() ?? 0) + 1;
    // keep recent 45 days compact
    if (_doneDay.length > 45) {
      final keys = _doneDay.keys.toList()..sort();
      for (final old in keys.take(_doneDay.length - 45)) {
        _doneDay.remove(old);
      }
    }
  }

  /// Records a unit result using FSRS-6.
  /// Only the first rating of a study day advances memory; same-day repeats give practice credit with half XP.
  GuildRating rate(String unitId, GuildWing wing, int tier, int fsrsGrade, {int? xpOverride}) {
    final t = now();
    final cur = mem(unitId);
    final wasSolid = cur != null && cur.clean && cur.s >= solidDays;
    final baseXp = xpOverride ?? (fsrsGrade >= Fsrs.good ? 10 : (fsrsGrade == Fsrs.hard ? 6 : 2));

    _bumpToday();
    _badges['${wing.name}:$tier'] = ((_badges['${wing.name}:$tier'] as num?)?.toInt() ?? 0) + 1;

    if (cur != null && studyDay(cur.last) == studyDay(t)) {
      store.touch();
      return GuildRating(moved: false, becameSolid: false, xp: max(1, baseXp ~/ 2));
    }

    final elapsed = cur == null ? 0.0 : max(0.0, (t - cur.last) / dayMs);
    final (ns, nd) = Fsrs.next(cur?.s ?? 0.0, cur?.d ?? 5.0, elapsed, fsrsGrade);
    final ivDays = max(1.0, Fsrs.interval(ns));
    final dueMs = studyStart(t) + (ivDays * dayMs).round();
    final clean = fsrsGrade != Fsrs.again;
    final nextMem = GuildMem(
      ns,
      dueMs,
      (cur?.reps ?? 0) + 1,
      (cur?.lapses ?? 0) + (clean ? 0 : 1),
      t,
      clean,
      nd,
    );
    _units[unitId] = nextMem.toJson();
    store.touch();

    final isNowSolid = nextMem.clean && nextMem.s >= solidDays;
    return GuildRating(moved: true, becameSolid: !wasSolid && isNowSolid, xp: baseXp);
  }

  List<String> dueIds(GuildWing wing, int rank, {String banner = 'toefl'}) {
    final out = <String>[];
    for (final (id, tier) in book.unitsIn(wing, banner: banner)) {
      if (tierOpen(tier, rank) && isDue(id)) out.add(id);
    }
    return out;
  }

  WingStat wingStat(GuildWing wing, int rank, {String banner = 'toefl'}) {
    var total = 0, started = 0, sCount = 0, dCount = 0;
    for (final (id, tier) in book.unitsIn(wing, banner: banner)) {
      if (!tierOpen(tier, rank)) continue;
      total++;
      final m = mem(id);
      if (m != null) {
        started++;
        if (m.clean && m.s >= solidDays) sCount++;
        if (m.due < studyStart(now()) + dayMs) dCount++;
      }
    }
    return WingStat(total: total, started: started, solid: sCount, due: dCount);
  }

  int dueTotal(int rank, {String banner = 'toefl', int lawDue = 0}) {
    var n = lawDue;
    for (final w in const [GuildWing.speak, GuildWing.listen, GuildWing.read, GuildWing.write]) {
      n += dueIds(w, rank, banner: banner).length;
    }
    return n;
  }

  /// Picks the first due unit (by wing priority) or, when none due, first unstarted open unit.
  (GuildWing wing, String unitId)? nextPriority(int rank, {String banner = 'toefl'}) {
    const wings = [GuildWing.speak, GuildWing.listen, GuildWing.read, GuildWing.write];
    for (final w in wings) {
      final d = dueIds(w, rank, banner: banner);
      if (d.isNotEmpty) return (w, d.first);
    }
    for (final w in wings) {
      for (final (id, tier) in book.unitsIn(w, banner: banner)) {
        if (tierOpen(tier, rank) && mem(id) == null) return (w, id);
      }
    }
    return null;
  }

  void recordExam({
    required String mode,
    required int tier,
    required int score,
    required Map<String, int> skills,
  }) {
    _bumpToday();
    _exams.add({'t': now(), 'mode': mode, 'tier': tier, 'score': score, 'skills': skills});
    if (_exams.length > 30) {
      _exams.removeRange(0, _exams.length - 30);
    }
    store.touch();
  }

  List<Map<String, dynamic>> get examHistory => [
    for (final e in _exams)
      if (e is Map) Map<String, dynamic>.from(e),
  ];
}
