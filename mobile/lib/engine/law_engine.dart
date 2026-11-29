/// The memory of the kingdom's laws, kept in the store under `law` (in each kingdom's own part of the store), with
/// the same rules as the words: only the first review of a study day moves it. A Decree has one FSRS memory for its
/// schedule and one per facet (forming it, recognising it, building with it, noticing it), stored as `id#facet`; a
/// Decree is sealed when every facet it trains is solid. Saves from before facets existed fall back to the
/// Decree's own memory, so no seal is lost. Grammar never changes the words' schedule, the gate on new words, a title or
/// a coronation trial.
library;

import 'dart:math';

import '../data/law.dart';
import '../data/store.dart';
import 'engine.dart';
import 'fsrs.dart';

enum LawState { locked, open, learned, sealed }

/// what an exercise trains: producing the form, recognising it, building with it, noticing a wrong one
enum Facet { form, recognise, build, notice }

class LawEngine {
  final Store store;
  final LawBook book;
  final int Function() now;
  LawEngine(this.store, this.book, {int Function()? clock})
    : now = clock ?? (() => DateTime.now().millisecondsSinceEpoch);

  /// `{decree id: memory as in mem, '@' + tier: 1 once that tier's hearing (Sidang) is passed}`
  Map<String, dynamic> get _law => store.map('law');

  Mem? mem(Decree d) => Mem.from(_law[d.id]);

  static Facet facetOf(ExKind k) => switch (k) {
    ExKind.fill || ExKind.listen || ExKind.table => Facet.form,
    ExKind.choose || ExKind.pair || ExKind.match || ExKind.sort => Facet.recognise,
    ExKind.build || ExKind.change || ExKind.write => Facet.build,
    ExKind.fix || ExKind.why => Facet.notice,
  };

  /// the facets a Decree's exercises train, in a fixed order
  static List<Facet> facets(Decree d) {
    final set = {for (final e in d.exs) facetOf(e.kind)};
    return [
      for (final f in Facet.values)
        if (set.contains(f)) f,
    ];
  }

  Mem? facetMem(Decree d, Facet f) => Mem.from(_law['${d.id}#${f.name}']);

  static bool _solid(Mem m) => m.clean && m.s >= Engine.solidDays;

  /// whether one facet of a learned Decree is solid (an older save without facets: the Decree's own memory)
  bool facetSolid(Decree d, Facet f) {
    final m = facetMem(d, f) ?? mem(d);
    return m != null && _solid(m);
  }

  bool sealedTier(int tier) => _law['@$tier'] == 1;

  /// the tiers open to this learner: up to the one above the title held in this kingdom
  bool tierOpen(int tier, int rank) => tier <= min(rank + 1, Engine.maxRank);

  LawState state(Decree d, int rank) {
    final m = mem(d);
    if (m != null) return facets(d).every((f) => facetSolid(d, f)) ? LawState.sealed : LawState.learned;
    if (!tierOpen(d.tier, rank)) return LawState.locked;
    // in order: a Decree opens once the one before it in its tier has been learned
    final list = book.tier(d.tier);
    final i = list.indexOf(d);
    if (i <= 0 || mem(list[i - 1]) != null) return LawState.open;
    return LawState.locked;
  }

  /// the Decree to learn next: the first open one, lowest tier first
  Decree? next(int rank) {
    for (final d in book.decrees) {
      if (state(d, rank) == LawState.open) return d;
    }
    return null;
  }

  /// Decrees whose review is due by the end of today's study day
  List<Decree> due() {
    final end = Engine.studyStart(now()) + Engine.day;
    return [
      for (final d in book.decrees)
        if (mem(d) != null && (mem(d)!.due <= end || facets(d).any((f) => (facetMem(d, f)?.due ?? end + 1) <= end))) d,
    ];
  }

  int learnedIn(int tier) => book.tier(tier).where((d) => mem(d) != null).length;
  int sealedIn(int tier, int rank) => book.tier(tier).where((d) => state(d, rank) == LawState.sealed).length;

  /// the rating a round of exercises earns: all right good, two thirds hard, less again
  static int rating(int right, int total) {
    if (total == 0) return Fsrs.again;
    final share = right / total;
    if (share >= 1) return Fsrs.good;
    if (share >= 2 / 3) return Fsrs.hard;
    return Fsrs.again;
  }

  /// Records a round on a Decree (first learning or a review): the Decree's memory from the whole round, and each
  /// facet's from its own exercises ([byFacet]: right first time, asked). The same study day again changes nothing.
  /// Returns true when the memory moved.
  bool record(Decree d, int right, int total, {Map<Facet, (int, int)>? byFacet}) {
    final t = now();
    final old = mem(d);
    if (old != null && Engine.studyDay(old.last) == Engine.studyDay(t)) return false;
    _law[d.id] = _step(old, rating(right, total), t).toJson();
    byFacet?.forEach((f, rn) {
      final key = '${d.id}#${f.name}';
      final fm = Mem.from(_law[key]);
      if (fm != null && Engine.studyDay(fm.last) == Engine.studyDay(t)) return;
      _law[key] = _step(fm, rating(rn.$1, rn.$2), t).toJson();
    });
    store.touch();
    return true;
  }

  static Mem _step(Mem? old, int g, int t) {
    final elapsed = old == null ? 0.0 : max(0.0, (t - old.last) / Engine.day);
    final (s, dd) = Fsrs.next(old?.s ?? 0, old?.d ?? 5, elapsed, g);
    final m = old ?? Mem(0, t, 0, 0, t, false, 5);
    if (old != null && g == Fsrs.again) m.lapses++;
    m
      ..s = s
      ..d = dd
      ..reps = m.reps + 1
      ..last = t
      ..clean = g >= Fsrs.good;
    final days = max(1, Fsrs.interval(s).round());
    m.due = Engine.studyStart(t) + days * Engine.day;
    return m;
  }

  /// the hearing of a tier: twelve questions from all its Decrees, passed with ten right
  static const hearingSize = 12, hearingPass = 10;

  bool canHear(int tier) => book.tier(tier).isNotEmpty && book.tier(tier).every((d) => mem(d) != null);

  void passHearing(int tier) {
    _law['@$tier'] = 1;
    store.touch();
  }

  /// Exercises for a round on [d]. Learning: up to [n] exercises across at least four kinds where the Decree has
  /// them, every kind before any repeats. A review: three exercises of different kinds, starting where the last
  /// review left off so the sentences change.
  List<Ex> round(Decree d, {bool learning = false, int n = 10, int? seed}) {
    final r = Random(seed ?? now() ~/ Engine.day + d.id.hashCode);
    final byKind = <ExKind, List<Ex>>{};
    for (final e in d.exs) {
      (byKind[e.kind] ??= []).add(e);
    }
    for (final l in byKind.values) {
      l.shuffle(r);
    }
    final kinds = byKind.keys.toList()..shuffle(r);
    if (!learning) {
      // a review asks first about the facets that need it most: never asked, then due soonest, then weakest
      int need(ExKind k) {
        final m = facetMem(d, facetOf(k));
        return m == null ? -1 << 40 : m.due + (m.s * Engine.day).round();
      }

      kinds.sort((a, b) => need(a).compareTo(need(b)));
      // one kind per facet before a second kind of the same facet
      final seen = <Facet>{};
      final first = [
        for (final k in kinds)
          if (seen.add(facetOf(k))) k,
      ];
      final rest = [
        for (final k in kinds)
          if (!first.contains(k)) k,
      ];
      kinds
        ..clear()
        ..addAll([...first, ...rest]);
    }
    final want = learning ? n : 3;
    final out = <Ex>[];
    var pass = 0;
    while (out.length < want) {
      var added = false;
      for (final k in kinds) {
        final l = byKind[k]!;
        if (pass < l.length && out.length < want) {
          out.add(l[pass]);
          added = true;
        }
      }
      if (!added) break;
      pass++;
    }
    return out;
  }

  /// questions for a tier's hearing: drawn evenly from its Decrees
  List<(Decree, Ex)> hearing(int tier, {int? seed}) {
    final r = Random(seed ?? now());
    final all = <(Decree, Ex)>[
      for (final d in book.tier(tier))
        for (final e in d.exs)
          if (e.kind != ExKind.write) (d, e),
    ]..shuffle(r);
    final seen = <String, int>{};
    final out = <(Decree, Ex)>[];
    // at most two from one Decree before the rest, so every law is heard
    for (final q in all) {
      if ((seen[q.$1.id] ?? 0) >= 2) continue;
      seen[q.$1.id] = (seen[q.$1.id] ?? 0) + 1;
      out.add(q);
      if (out.length == hearingSize) return out;
    }
    for (final q in all) {
      if (out.length == hearingSize) break;
      if (!out.contains(q)) out.add(q);
    }
    return out;
  }

  /// The kind of slip a wrong form in a vocabulary gap shows, for the bridge to the right Decree (Aldmere):
  /// past, ing, plural, third (he works), comparative, superlative. Null when it cannot be told.
  static String? slipKind(String pos, String base, String form) {
    final f = form.toLowerCase(), b = base.toLowerCase();
    if (f == b) return null;
    if (pos.startsWith('v')) {
      if (f.endsWith('ing')) return 'ing';
      if (f.endsWith('ed') || !f.startsWith(b.substring(0, min(2, b.length)))) return 'past';
      if (f.endsWith('s')) return 'third';
      return 'past';
    }
    if (pos.startsWith('n')) return 'plural';
    if (pos.startsWith('adj') || pos == 'a') {
      if (f.endsWith('est')) return 'superlative';
      if (f.endsWith('er')) return 'comparative';
    }
    return null;
  }
}
