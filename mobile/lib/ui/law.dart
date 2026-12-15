// Hukum Negeri: the Hall of Laws of a kingdom (its Decrees by title, sealed or not), a Decree learned (the
// Chronicler's tale, the rule, then exercises of many kinds), reviews, and a tier's hearing (Sidang).
// The exercise screen stays plain like the learning screen; ornament lives in the Hall.
import 'dart:math';

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/lang.dart';
import '../data/law.dart';
import '../engine/engine.dart';
import '../engine/law_engine.dart';
import 'icons.dart';
import 'motion.dart';
import 'surfaces.dart';
import 'theme.dart';
import 'widgets.dart';

LawEngine lawOf(LawBook book) => LawEngine(App.I.store, book, clock: App.I.engine.now);

String _hallName() =>
    tr('Balai Hukum', 'Hall of Laws', 'Sala de Leyes', 'Salle des Lois', 'Halle der Gesetze', 'Salão das Leis');

/// Opens the Hall of Laws of the kingdom being played.
Future<void> openLawHall(BuildContext context) =>
    Navigator.of(context).push(pageTurnRoute<void>(context, const LawHall()));

/// The way into the Hall of Laws, on the kingdom's page and on Today: what is waiting there.
class LawCard extends StatefulWidget {
  const LawCard({super.key});

  @override
  State<LawCard> createState() => _LawCardState();
}

class _LawCardState extends State<LawCard> {
  late Future<LawBook> _book = LawBook.load(App.I.realm);
  String _realm = App.I.realm;

  @override
  Widget build(BuildContext context) {
    if (_realm != App.I.realm) {
      _realm = App.I.realm;
      _book = LawBook.load(_realm);
    }
    final pal = Look.of(context).pal;
    return FutureBuilder<LawBook>(
      future: _book,
      builder: (context, snap) {
        final book = snap.data;
        if (book == null || book.decrees.isEmpty) return const SizedBox.shrink();
        final law = lawOf(book);
        final rank = App.I.engine.rank;
        final due = law.due().length;
        final next = law.next(rank);
        final sealed = [for (var t = 0; t <= Engine.maxRank; t++) law.sealedIn(t, rank)].fold(0, (a, b) => a + b);
        final line = due > 0
            ? tr(
                '$due hukum menunggu ulangan',
                '$due laws waiting for review',
                '$due leyes esperan repaso',
                '$due lois attendent une révision',
                '$due Gesetze warten auf Wiederholung',
                '$due leis esperam revisão',
              )
            : next != null
            ? '${tr('Berikutnya', 'Next', 'Siguiente', 'Ensuite', 'Als Nächstes', 'Próxima')}: ${next.name}'
            : tr(
                'Semua hukum yang terbuka sudah dipelajari.',
                'Every open law has been learned.',
                'Todas las leyes abiertas están aprendidas.',
                'Toutes les lois ouvertes sont apprises.',
                'Alle offenen Gesetze sind gelernt.',
                'Todas as leis abertas foram aprendidas.',
              );
        return Press(
          label: '${_hallName()}. $line',
          onTap: () => openLawHall(context),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: pal.field,
              border: Border.all(color: due > 0 ? Look.of(context).accent : pal.line, width: due > 0 ? 1.6 : 1),
              borderRadius: BorderRadius.circular(Rad.folio),
            ),
            child: Row(
              children: [
                CodexIcon(Glyph.scales, color: pal.ink),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_hallName(), style: T.display(21, pal.ink)),
                      Text(line, style: T.body(15, pal.muted)),
                    ],
                  ),
                ),
                if (sealed > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Row(
                      children: [
                        const DecreeSeal(LawState.sealed),
                        const SizedBox(width: 4),
                        Text('$sealed', style: T.body(15, pal.ink, w: FontWeight.w600)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Under a vocabulary gap answered in the wrong form: the name of the law for that form; a tap shows its rule.
class SlipLaw extends StatefulWidget {
  final String? kind;
  const SlipLaw(this.kind, {super.key});

  @override
  State<SlipLaw> createState() => _SlipLawState();
}

class _SlipLawState extends State<SlipLaw> {
  late final Future<LawBook> _book = LawBook.load(App.I.realm);

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    if (kind == null) return const SizedBox.shrink();
    final pal = Look.of(context).pal;
    return FutureBuilder<LawBook>(
      future: _book,
      builder: (context, snap) {
        final d = snap.data?.forSlip(kind);
        if (d == null) return const SizedBox.shrink();
        return Align(
          alignment: Alignment.centerLeft,
          child: Press(
            label: '${tr('Hukum', 'Law', 'Ley', 'Loi', 'Gesetz', 'Lei')}: ${d.name}',
            onTap: () => notice(context, title: d.name, text: d.rule),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CodexIcon(Glyph.scales, size: 18, color: pal.muted),
                  const SizedBox(width: 6),
                  Text(
                    '${tr('Hukum', 'Law', 'Ley', 'Loi', 'Gesetz', 'Lei')}: ${d.name}',
                    style: T.body(15.5, pal.ink, w: FontWeight.w600).copyWith(decoration: TextDecoration.underline),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The page under a page: back arrow and a title
class _Head extends StatelessWidget {
  final String title;
  const _Head(this.title);

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    return Row(
      children: [
        Press(
          onTap: () => Navigator.of(context).maybePop(),
          label: tr('Kembali', 'Back', 'Volver', 'Retour', 'Zurück', 'Voltar'),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(child: CodexIcon(Glyph.arrowQuill, size: 22, color: pal.ink)),
          ),
        ),
        Expanded(
          child: Text(title, style: T.display(25, pal.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

/// a Decree's seal: empty (open), red wax (learned), gold (sealed), a dot (locked)
class DecreeSeal extends StatelessWidget {
  final LawState state;
  const DecreeSeal(this.state, {super.key});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final (fill, edge) = switch (state) {
      LawState.sealed => (pal.gold, pal.gold),
      LawState.learned => (pal.dark ? const Color(0xFFB8463C) : const Color(0xFF8E1B16), pal.ink),
      LawState.open => (Colors.transparent, pal.ink),
      LawState.locked => (Colors.transparent, pal.line),
    };
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(color: edge, width: 1.6),
      ),
      child: state == LawState.sealed ? Center(child: CodexIcon(Glyph.waxCheck, size: 13, color: pal.onAccent)) : null,
    );
  }
}

String stateName(LawState s) => switch (s) {
  LawState.sealed => tr('bersegel', 'sealed', 'sellada', 'scellée', 'besiegelt', 'selada'),
  LawState.learned => tr('dipelajari', 'learned', 'aprendida', 'apprise', 'gelernt', 'aprendida'),
  LawState.open => tr('terbuka', 'open', 'abierta', 'ouverte', 'offen', 'aberta'),
  LawState.locked => tr('terkunci', 'locked', 'cerrada', 'fermée', 'gesperrt', 'trancada'),
};

class LawHall extends StatefulWidget {
  const LawHall({super.key});

  @override
  State<LawHall> createState() => _LawHallState();
}

class _LawHallState extends State<LawHall> {
  late final Future<LawBook> _book = LawBook.load(App.I.realm);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) => Leaf(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
        child: FutureBuilder<LawBook>(
          future: _book,
          builder: (context, snap) {
            final book = snap.data;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Head('${_hallName()} · ${App.I.kingdom.name}'),
                Expanded(child: book == null ? const SizedBox.shrink() : _HallBody(book)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HallBody extends StatelessWidget {
  final LawBook book;
  const _HallBody(this.book);

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final law = lawOf(book);
    final rank = App.I.engine.rank;
    final due = law.due();
    final next = law.next(rank);
    if (book.decrees.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          tr(
            'Kitab Hukum negeri ini sedang ditulis. Kembali lagi nanti.',
            'This kingdom’s book of laws is still being written. Come back later.',
            'El libro de leyes de este reino aún se está escribiendo. Vuelve más tarde.',
            'Le livre des lois de ce royaume est encore en cours d’écriture. Reviens plus tard.',
            'Das Gesetzbuch dieses Reiches wird noch geschrieben. Komm später wieder.',
            'O livro de leis deste reino ainda está sendo escrito. Volte mais tarde.',
          ),
          style: T.body(16, pal.muted),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 28),
      children: [
        Text(
          tr(
            'Kosakata adalah kata-kata negeri ini; tata bahasa adalah hukumnya. Setiap Dekrit dipelajari sekali, lalu diulang sampai bersegel emas.',
            'Vocabulary is this kingdom’s words; grammar is its law. Each Decree is learned once, then reviewed until it is sealed in gold.',
            'El vocabulario son las palabras de este reino; la gramática, su ley. Cada Decreto se aprende una vez y se repasa hasta sellarlo en oro.',
            'Le vocabulaire, ce sont les mots de ce royaume ; la grammaire, sa loi. Chaque Décret s’apprend une fois, puis se révise jusqu’au sceau d’or.',
            'Der Wortschatz sind die Wörter dieses Reiches, die Grammatik sein Gesetz. Jedes Dekret wird einmal gelernt und dann wiederholt, bis es in Gold besiegelt ist.',
            'O vocabulário são as palavras deste reino; a gramática, sua lei. Cada Decreto se aprende uma vez e se revisa até ser selado em ouro.',
          ),
          style: T.display(16.5, pal.ink, italic: true),
        ),
        const SizedBox(height: 14),
        if (due.isNotEmpty || next != null) ...[
          FolioCard(
            strong: due.isNotEmpty,
            accentEdge: due.isNotEmpty ? Look.of(context).accent : null,
            child: due.isNotEmpty
                ? InkButton(
                    tr(
                      'Ulang ${due.length} hukum',
                      'Review ${due.length} laws',
                      'Repasar ${due.length} leyes',
                      'Réviser ${due.length} lois',
                      '${due.length} Gesetze wiederholen',
                      'Revisar ${due.length} leis',
                    ),
                    onTap: () => Navigator.of(context)
                        .push(paperRoute<void>(context, DecreeRun(book: book, decrees: due, learning: false))),
                  )
                : InkButton(
                    '${tr('Pelajari', 'Learn', 'Aprender', 'Apprendre', 'Lernen', 'Aprender')}: ${next!.name}',
                    onTap: () => Navigator.of(context)
                        .push(paperRoute<void>(context, DecreeRun(book: book, decrees: [next], learning: true))),
                  ),
          ),
          const SizedBox(height: 10),
        ],
        for (var t = 0; t <= Engine.maxRank; t++)
          if (book.tier(t).isNotEmpty && law.tierOpen(t, rank)) _TierBlock(book: book, law: law, tier: t, rank: rank),
        if (rank < Engine.maxRank) ...[
          const SizedBox(height: Space.md),
          Text(
            tr(
              'Bab berikutnya (Hukum ${rankNames[rank + 1]}) terbuka otomatis saat mencapai gelar ${rankNames[rank + 1]}.',
              'The next chapter (Laws of the ${rankNames[rank + 1]}) unlocks automatically at ${rankNames[rank + 1]}.',
              'El siguiente capítulo se desbloquea automáticamente al alcanzar ${rankNames[rank + 1]}.',
              'Le chapitre suivant se débloque automatiquement au rang de ${rankNames[rank + 1]}.',
              'Das nächste Kapitel wird automatisch mit dem Titel ${rankNames[rank + 1]} freigeschaltet.',
              'O próximo capítulo é desbloqueado automaticamente ao alcançar ${rankNames[rank + 1]}.',
            ),
            textAlign: TextAlign.center,
            style: T.body(13.5, pal.muted, height: 1.4),
          ),
        ],
      ],
    );
  }
}

class _TierBlock extends StatefulWidget {
  final LawBook book;
  final LawEngine law;
  final int tier, rank;
  const _TierBlock({required this.book, required this.law, required this.tier, required this.rank});

  @override
  State<_TierBlock> createState() => _TierBlockState();
}

class _TierBlockState extends State<_TierBlock> {
  late bool _expanded = widget.tier == 0 || widget.tier == widget.rank;

  @override
  void didUpdateWidget(_TierBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rank != widget.rank && widget.tier == widget.rank) {
      _expanded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final list = widget.book.tier(widget.tier);
    final open = widget.law.tierOpen(widget.tier, widget.rank);
    final sealed = widget.law.sealedIn(widget.tier, widget.rank);
    final learned = widget.law.learnedIn(widget.tier);
    final title = '${tr('Hukum', 'Laws of the', 'Leyes del', 'Lois du', 'Gesetze des', 'Leis do')} ${rankNames[widget.tier]}';
    final summary = tr(
      '$learned dari ${list.length} · $sealed bersegel',
      '$learned of ${list.length} · $sealed sealed',
      '$learned de ${list.length} · $sealed selladas',
      '$learned sur ${list.length} · $sealed scellées',
      '$learned von ${list.length} · $sealed besiegelt',
      '$learned de ${list.length} · $sealed seladas',
    );
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: pal.field,
          border: Border.all(
            color: widget.law.sealedTier(widget.tier) ? pal.gold : pal.line,
            width: widget.law.sealedTier(widget.tier) ? 1.6 : 1,
          ),
          borderRadius: BorderRadius.circular(Rad.folio),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              expanded: _expanded,
              label: '$title, $summary',
              child: Press(
                onTap: () => setState(() => _expanded = !_expanded),
                label: title,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      Shield(widget.tier, width: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: T.display(21, open ? pal.ink : pal.muted)),
                            Text(summary, style: T.body(14, pal.muted)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      CodexIcon(Glyph.chevronDown, size: 18, color: pal.muted, flipY: _expanded),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: Dur.of(Dur.out, look.calm),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 6),
                        for (final d in list)
                          _DecreeRow(book: widget.book, law: widget.law, d: d, rank: widget.rank),
                        if (widget.law.sealedTier(widget.tier))
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              tr(
                                'Sidang dimenangkan. Hukum ini milikmu.',
                                'Hearing won. These laws are yours.',
                                'Audiencia ganada. Estas leyes son tuyas.',
                                'Audience gagnée. Ces lois sont à toi.',
                                'Anhörung gewonnen. Diese Gesetze gehören dir.',
                                'Audiência vencida. Estas leis são suas.',
                              ),
                              style: T.body(14.5, pal.good, w: FontWeight.w600),
                            ),
                          )
                        else if (widget.law.canHear(widget.tier))
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: InkButton(
                              tr(
                                'Hadapi Sidang',
                                'Face the hearing',
                                'Afrontar la audiencia',
                                'Affronter l’audience',
                                'Zur Anhörung',
                                'Enfrentar a audiência',
                              ),
                              outline: true,
                              onTap: () => Navigator.of(context)
                                  .push(paperRoute<void>(context, Hearing(book: widget.book, tier: widget.tier))),
                            ),
                          ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _DecreeRow extends StatelessWidget {
  final LawBook book;
  final LawEngine law;
  final Decree d;
  final int rank;
  const _DecreeRow({required this.book, required this.law, required this.d, required this.rank});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final s = law.state(d, rank);
    return Press(
      label: '${d.name}, ${stateName(s)}',
      onTap: s == LawState.locked
          ? null
          : () =>
                Navigator.of(context)
                    .push(paperRoute<void>(context, DecreeRun(book: book, decrees: [d], learning: law.mem(d) == null))),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            DecreeSeal(s),
            const SizedBox(width: 12),
            Expanded(
              child: Text(d.name, style: T.body(16.5, s == LawState.locked ? pal.muted : pal.ink, w: FontWeight.w500)),
            ),
            if (s == LawState.learned) FacetMarks(law: law, d: d),
          ],
        ),
      ),
    );
  }
}

/// how many sides of a learned Decree are already solid: a filled mark for each, a hollow one for the rest
class FacetMarks extends StatelessWidget {
  final LawEngine law;
  final Decree d;
  const FacetMarks({super.key, required this.law, required this.d});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final fs = LawEngine.facets(d);
    final solid = fs.where((f) => law.facetSolid(d, f)).length;
    return Semantics(
      label: tr(
        '$solid dari ${fs.length} sisi kukuh',
        '$solid of ${fs.length} sides solid',
        '$solid de ${fs.length} facetas firmes',
        '$solid facettes solides sur ${fs.length}',
        '$solid von ${fs.length} Seiten fest',
        '$solid de ${fs.length} facetas firmes',
      ),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final f in fs)
            Container(
              width: 9,
              height: 9,
              margin: const EdgeInsets.only(left: 4),
              decoration: BoxDecoration(
                color: law.facetSolid(d, f) ? look.accent : null,
                border: Border.all(color: law.facetSolid(d, f) ? look.accent : look.pal.muted, width: 1.4),
                borderRadius: BorderRadius.circular(Rad.sharp),
              ),
            ),
        ],
      ),
    );
  }
}

/// the tale with its forms set apart: bold and underlined, never colour alone
Widget storyText(BuildContext context, String story, {double size = 19}) {
  final pal = Look.of(context).pal;
  final spans = <TextSpan>[];
  final re = RegExp(r'\[([^\]]+)\]');
  var at = 0;
  for (final m in re.allMatches(story)) {
    if (m.start > at) spans.add(TextSpan(text: story.substring(at, m.start)));
    spans.add(
      TextSpan(
        text: m.group(1),
        style: TextStyle(
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.underline,
          decorationColor: Look.of(context).accent,
          decorationThickness: 2,
        ),
      ),
    );
    at = m.end;
  }
  if (at < story.length) spans.add(TextSpan(text: story.substring(at)));
  return Text.rich(TextSpan(style: T.display(size, pal.ink, height: 1.5), children: spans));
}

/// A round on one or more Decrees: learning (tale, rule, then exercises) or a review (three exercises each).
class DecreeRun extends StatefulWidget {
  final LawBook book;
  final List<Decree> decrees;
  final bool learning;
  const DecreeRun({super.key, required this.book, required this.decrees, required this.learning});

  @override
  State<DecreeRun> createState() => _DecreeRunState();
}

class _DecreeRunState extends State<DecreeRun> {
  late final LawEngine _law = lawOf(widget.book);
  late final List<(Decree, Ex)> _items = [
    for (final d in widget.decrees)
      for (final e in _law.round(d, learning: widget.learning)) (d, e),
  ];

  /// 0 tale, 1 rule, 2 exercises, 3 done (a review starts at 2)
  late int _page = widget.learning ? 0 : 2;
  int _i = 0, _xp = 0;
  final Map<String, (int, int)> _score = {};
  final Map<String, Map<Facet, (int, int)>> _facets = {};

  void _answered(bool right, {bool firstTry = true}) {
    final (d, e) = _items[_i];
    final ok = right && firstTry ? 1 : 0;
    final (r, n) = _score[d.id] ?? (0, 0);
    _score[d.id] = (r + ok, n + 1);
    final f = LawEngine.facetOf(e.kind);
    final fs = _facets[d.id] ??= {};
    final (fr, fn) = fs[f] ?? (0, 0);
    fs[f] = (fr + ok, fn + 1);
    if (right) _xp += firstTry ? 10 : 5;
    setState(() {
      if (_i + 1 < _items.length) {
        _i++;
      } else {
        _finish();
      }
    });
  }

  void _finish() {
    var moved = false;
    for (final d in widget.decrees) {
      final (r, n) = _score[d.id] ?? (0, 0);
      moved = _law.record(d, r, n, byFacet: _facets[d.id]) || moved;
    }
    // a round already counted today is practice: half the experience
    final xp = moved ? _xp : max(1, _xp ~/ 2);
    App.I.game.bonus(xp);
    _xp = xp;
    App.I.store.flush();
    App.I.changed();
    _page = 3;
  }

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final d = widget.decrees.first;
    final Widget body = switch (_page) {
      0 => _Tale(decree: d, onNext: () => setState(() => _page = 1)),
      1 => _RuleCard(decree: d, onNext: () => setState(() => _page = 2)),
      2 =>
        _items.isEmpty
            ? const SizedBox.shrink()
            : ExerciseView(
                key: ValueKey('ex$_i'),
                book: widget.book,
                decree: _items[_i].$1,
                ex: _items[_i].$2,
                onDone: _answered,
              ),
      _ => _Done(score: _score, xp: _xp, learning: widget.learning),
    };
    return Leaf(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _Head(widget.decrees.length == 1 ? d.name : _hallName())),
              if (_page == 2) Text('${_i + 1} / ${_items.length}', style: T.body(15, pal.muted)),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: AnimatedSwitcher(
              duration: Dur.of(Dur.enter, Look.of(context).calm),
              reverseDuration: Duration.zero,
              child: KeyedSubtree(key: ValueKey('p$_page$_i'), child: body),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tale extends StatelessWidget {
  final Decree decree;
  final VoidCallback onNext;
  const _Tale({required this.decree, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Label(
          tr(
            'Kisah dari Kronik',
            'From the Chronicle',
            'De la Crónica',
            'De la Chronique',
            'Aus der Chronik',
            'Da Crônica',
          ),
        ),
        const SizedBox(height: 12),
        Expanded(child: SingleChildScrollView(child: storyText(context, decree.story, size: 22))),
        InkButton(tr('Lanjut', 'Next', 'Seguir', 'Suite', 'Weiter', 'Seguir'), onTap: onNext),
      ],
    );
  }
}

class _RuleCard extends StatelessWidget {
  final Decree decree;
  final VoidCallback onNext;
  const _RuleCard({required this.decree, required this.onNext});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Label(tr('Bunyi hukumnya', 'The law reads', 'La ley dice', 'La loi dit', 'Das Gesetz lautet', 'A lei diz')),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          decoration: BoxDecoration(
            color: pal.field,
            border: Border.all(color: pal.gold, width: 1.2),
            borderRadius: BorderRadius.circular(Rad.folio),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(decree.name, style: T.display(22, pal.ink)),
              const SizedBox(height: 8),
              Text(decree.rule, style: T.body(17.5, pal.ink, height: 1.5)),
            ],
          ),
        ),
        const Spacer(),
        InkButton(
          tr(
            'Mulai latihan',
            'Start the exercises',
            'Empezar los ejercicios',
            'Commencer les exercices',
            'Übungen beginnen',
            'Começar os exercícios',
          ),
          onTap: onNext,
        ),
      ],
    );
  }
}

class _Done extends StatelessWidget {
  final Map<String, (int, int)> score;
  final int xp;
  final bool learning;
  const _Done({required this.score, required this.xp, required this.learning});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    var r = 0, n = 0;
    for (final s in score.values) {
      r += s.$1;
      n += s.$2;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        const Center(child: Seal(size: 72)),
        const SizedBox(height: 16),
        Text(
          tr(
            '$r benar dari $n pada percobaan pertama',
            '$r right out of $n at the first try',
            '$r bien de $n al primer intento',
            '$r justes sur $n du premier coup',
            '$r von $n beim ersten Versuch richtig',
            '$r certas de $n na primeira tentativa',
          ),
          textAlign: TextAlign.center,
          style: T.display(24, pal.ink),
        ),
        const SizedBox(height: 6),
        Text(
          learning
              ? tr(
                  'Tercatat. Hukum ini akan datang lagi untuk diulang.',
                  'Noted. This law will come back to be reviewed.',
                  'Anotado. Esta ley volverá para repasarla.',
                  'Noté. Cette loi reviendra pour être révisée.',
                  'Verzeichnet. Dieses Gesetz kommt zur Wiederholung zurück.',
                  'Registrado. Esta lei voltará para ser revisada.',
                )
              : '+$xp XP',
          textAlign: TextAlign.center,
          style: T.body(16, pal.muted),
        ),
        const Spacer(),
        InkButton(
          tr('Selesai', 'Done', 'Listo', 'Terminé', 'Fertig', 'Pronto'),
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// A tier's hearing: twelve questions from all its Decrees, passed with ten right. It seals the tier, never a title.
class Hearing extends StatefulWidget {
  final LawBook book;
  final int tier;
  const Hearing({super.key, required this.book, required this.tier});

  @override
  State<Hearing> createState() => _HearingState();
}

class _HearingState extends State<Hearing> {
  late final LawEngine _law = lawOf(widget.book);
  late final List<(Decree, Ex)> _qs = _law.hearing(widget.tier);
  int _i = 0, _right = 0;
  bool _done = false, _passed = false;

  void _answered(bool right, {bool firstTry = true}) {
    if (right && firstTry) _right++;
    setState(() {
      if (_i + 1 < _qs.length) {
        _i++;
        return;
      }
      _done = true;
      _passed = _right >= LawEngine.hearingPass;
      if (_passed) {
        _law.passHearing(widget.tier);
        App.I.game.bonus(60);
        App.I.engine.note('law', widget.tier);
        App.I.haptic(Buzz.heavy);
        App.I.sfx('seal');
      }
      App.I.store.flush();
      App.I.changed();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    return Leaf(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _Head(
                  '${tr('Sidang', 'Hearing', 'Audiencia', 'Audience', 'Anhörung', 'Audiência')} ${rankNames[widget.tier]}',
                ),
              ),
              if (!_done) Text('${_i + 1} / ${_qs.length}', style: T.body(15, pal.muted)),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _done
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 24),
                      if (_passed) const Center(child: Seal(size: 80)),
                      const SizedBox(height: 16),
                      Text(
                        _passed
                            ? tr(
                                'Engkau lulus Sidang: $_right dari ${_qs.length}. Hukum ${rankNames[widget.tier]} kini bersegel.',
                                'You passed the hearing: $_right of ${_qs.length}. The laws of the ${rankNames[widget.tier]} are sealed.',
                                'Has superado la audiencia: $_right de ${_qs.length}. Las leyes del ${rankNames[widget.tier]} quedan selladas.',
                                'Tu as réussi l’audience : $_right sur ${_qs.length}. Les lois du ${rankNames[widget.tier]} sont scellées.',
                                'Du hast die Anhörung bestanden: $_right von ${_qs.length}. Die Gesetze des ${rankNames[widget.tier]} sind besiegelt.',
                                'Você passou na audiência: $_right de ${_qs.length}. As leis do ${rankNames[widget.tier]} estão seladas.',
                              )
                            : tr(
                                '$_right dari ${_qs.length}. Butuh ${LawEngine.hearingPass}. Ulangi hukumnya, lalu kembali.',
                                '$_right of ${_qs.length}. It takes ${LawEngine.hearingPass}. Review the laws, then come back.',
                                '$_right de ${_qs.length}. Hacen falta ${LawEngine.hearingPass}. Repasa las leyes y vuelve.',
                                '$_right sur ${_qs.length}. Il en faut ${LawEngine.hearingPass}. Révise les lois, puis reviens.',
                                '$_right von ${_qs.length}. Nötig sind ${LawEngine.hearingPass}. Wiederhole die Gesetze und komm zurück.',
                                '$_right de ${_qs.length}. São precisos ${LawEngine.hearingPass}. Revise as leis e volte.',
                              ),
                        textAlign: TextAlign.center,
                        style: T.display(22, pal.ink),
                      ),
                      const Spacer(),
                      InkButton(
                        tr('Selesai', 'Done', 'Listo', 'Terminé', 'Fertig', 'Pronto'),
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ],
                  )
                : ExerciseView(
                    key: ValueKey('h$_i'),
                    book: widget.book,
                    decree: _qs[_i].$1,
                    ex: _qs[_i].$2,
                    onDone: _answered,
                  ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------------------------------------ exercises

/// the line that tells what an exercise wants, the same for every exercise of a kind
String instruction(ExKind k) => switch (k) {
  ExKind.fill => tr(
    'Isi bentuk yang tepat',
    'Write the right form',
    'Escribe la forma correcta',
    'Écris la bonne forme',
    'Schreib die richtige Form',
    'Escreva a forma certa',
  ),
  ExKind.choose => tr(
    'Pilih bentuk yang tepat',
    'Choose the right form',
    'Elige la forma correcta',
    'Choisis la bonne forme',
    'Wähle die richtige Form',
    'Escolha a forma certa',
  ),
  ExKind.build => tr(
    'Susun kalimatnya',
    'Put the sentence together',
    'Ordena la frase',
    'Remets la phrase en ordre',
    'Bau den Satz',
    'Monte a frase',
  ),
  ExKind.fix => tr(
    'Ketuk kata yang salah, lalu perbaiki',
    'Tap the wrong word, then correct it',
    'Toca la palabra incorrecta y corrígela',
    'Touche le mot faux, puis corrige-le',
    'Tippe das falsche Wort an und verbessere es',
    'Toque a palavra errada e corrija',
  ),
  ExKind.change => tr(
    'Ubah kalimatnya',
    'Change the sentence',
    'Cambia la frase',
    'Transforme la phrase',
    'Ändere den Satz',
    'Mude a frase',
  ),
  ExKind.match => tr('Pasangkan', 'Match them up', 'Empareja', 'Associe', 'Ordne zu', 'Combine'),
  ExKind.sort => tr(
    'Masukkan ke keranjang yang tepat',
    'Put each into the right basket',
    'Pon cada una en su cesta',
    'Range chacun dans le bon panier',
    'Leg jedes in den richtigen Korb',
    'Coloque cada um no cesto certo',
  ),
  ExKind.table => tr(
    'Isi tabelnya',
    'Fill in the table',
    'Completa la tabla',
    'Remplis le tableau',
    'Füll die Tabelle aus',
    'Preencha a tabela',
  ),
  ExKind.listen => tr(
    'Dengar, lalu tulis kata yang hilang',
    'Listen, then write the missing word',
    'Escucha y escribe la palabra que falta',
    'Écoute, puis écris le mot manquant',
    'Hör zu und schreib das fehlende Wort',
    'Ouça e escreva a palavra que falta',
  ),
  ExKind.pair => tr(
    'Mana yang benar?',
    'Which one is right?',
    '¿Cuál está bien?',
    'Laquelle est juste ?',
    'Welcher stimmt?',
    'Qual está certa?',
  ),
  ExKind.why => tr(
    'Hukum mana yang dipakai kalimat ini?',
    'Which law does this sentence follow?',
    '¿Qué ley sigue esta frase?',
    'Quelle loi suit cette phrase ?',
    'Welchem Gesetz folgt dieser Satz?',
    'Que lei esta frase segue?',
  ),
  ExKind.write => tr(
    'Tulis satu kalimatmu sendiri',
    'Write one sentence of your own',
    'Escribe una frase tuya',
    'Écris une phrase à toi',
    'Schreib einen eigenen Satz',
    'Escreva uma frase sua',
  ),
};

String changeName(String c) => switch (c) {
  'past' => tr('ke bentuk lampau', 'into the past', 'al pasado', 'au passé', 'in die Vergangenheit', 'para o passado'),
  'negative' => tr(
    'ke bentuk tidak',
    'into the negative',
    'a la negativa',
    'à la forme négative',
    'in die Verneinung',
    'para a negativa',
  ),
  'question' => tr(
    'menjadi pertanyaan',
    'into a question',
    'en pregunta',
    'en question',
    'in eine Frage',
    'em pergunta',
  ),
  'passive' => tr('ke bentuk pasif', 'into the passive', 'a la pasiva', 'au passif', 'ins Passiv', 'para a passiva'),
  'plural' => tr('ke bentuk jamak', 'into the plural', 'al plural', 'au pluriel', 'in den Plural', 'para o plural'),
  'singular' => tr(
    'ke bentuk tunggal',
    'into the singular',
    'al singular',
    'au singulier',
    'in den Singular',
    'para o singular',
  ),
  'reported' => tr(
    'menjadi kalimat tidak langsung',
    'into reported speech',
    'al estilo indirecto',
    'au discours indirect',
    'in die indirekte Rede',
    'para o discurso indireto',
  ),
  'formal' => tr(
    'menjadi lebih resmi',
    'into a more formal sentence',
    'a un registro más formal',
    'en plus soutenu',
    'in eine förmlichere Form',
    'para um registro mais formal',
  ),
  'polite' => tr(
    'menjadi lebih sopan',
    'into a more polite sentence',
    'a una forma más cortés',
    'en plus poli',
    'in eine höflichere Form',
    'para uma forma mais educada',
  ),
  'future' => tr('ke bentuk akan datang', 'into the future', 'al futuro', 'au futur', 'ins Futur', 'para o futuro'),
  'present' => tr(
    'ke bentuk sekarang',
    'into the present',
    'al presente',
    'au présent',
    'ins Präsens',
    'para o presente',
  ),
  'perfect' => tr(
    'ke bentuk perfect',
    'into the perfect',
    'al perfecto',
    'au passé composé',
    'ins Perfekt',
    'para o perfeito',
  ),
  'conditional' => tr(
    'menjadi kalimat pengandaian',
    'into a conditional',
    'en una condicional',
    'en phrase conditionnelle',
    'in einen Bedingungssatz',
    'em uma condicional',
  ),
  'wish' => tr(
    'menjadi keinginan (wish)',
    'into a wish',
    'en un deseo',
    'en un souhait',
    'in einen Wunsch',
    'em um desejo',
  ),
  'indirect' => tr(
    'menjadi pertanyaan tidak langsung',
    'into an indirect question',
    'en pregunta indirecta',
    'en question indirecte',
    'in eine indirekte Frage',
    'em pergunta indireta',
  ),
  'infinitive' => tr(
    'memakai bentuk infinitif',
    'using an infinitive',
    'con infinitivo',
    'avec un infinitif',
    'mit Infinitiv',
    'com infinitivo',
  ),
  'pronoun' => tr(
    'dengan kata ganti objek',
    'with object pronouns',
    'con pronombres de objeto',
    'avec des pronoms compléments',
    'mit Objektpronomen',
    'com pronomes oblíquos',
  ),
  _ => c,
};

/// what two answers have to agree on: case, outer punctuation and spaces aside, contractions written out
/// whether [text] holds [form] as whole words, accents counted as letters (é, ß, ã…)
bool hasForm(String text, String form) =>
    RegExp('(?<![\\p{L}\\p{N}])${RegExp.escape(norm(form))}(?![\\p{L}\\p{N}])', unicode: true).hasMatch(norm(text));

String norm(String s) {
  var t = s.trim().toLowerCase().replaceAll('’', "'").replaceAll(RegExp(r'\s+'), ' ');
  t = t.replaceAll(RegExp(r'[.!?¡¿,;:«»“”„‟‹›"]'), '').trim();
  const pairs = {
    "can't": 'cannot',
    "won't": 'will not',
    "n't": ' not',
    "'m": ' am',
    "'re": ' are',
    "'ve": ' have',
    "'ll": ' will',
  };
  pairs.forEach((a, b) => t = t.replaceAll(a, b));
  return t.replaceAll(RegExp(r'\s+'), ' ').trim();
}

class ExerciseView extends StatefulWidget {
  final LawBook book;
  final Decree decree;
  final Ex ex;
  final void Function(bool right, {bool firstTry}) onDone;
  const ExerciseView({super.key, required this.book, required this.decree, required this.ex, required this.onDone});

  @override
  State<ExerciseView> createState() => _ExerciseViewState();
}

class _ExerciseViewState extends State<ExerciseView> {
  final _field = TextEditingController();
  final List<TextEditingController> _cells = [];
  int _active = 0; // the table cell the letter keys type into
  late final Random _r = Random(widget.ex.f.join().hashCode);
  bool? _verdict;
  String _shown = '';
  bool _secondTry = false;

  // choose, pair, why
  late final List<String> _options = _makeOptions();
  // build
  late final List<String> _pool = _tiles();
  final List<int> _placed = [];
  // fix
  int? _tapped;
  // match
  late final List<(String, String)> _pairs = [
    for (final p in widget.ex.f[0].split(';'))
      if (p.contains('=')) (p.split('=')[0].trim(), p.split('=')[1].trim()),
  ];
  late final List<String> _rights = [for (final p in _pairs) p.$2]..shuffle(_r);
  int? _left;
  final Map<int, String> _matched = {};
  bool _slipped = false;
  // sort
  late final List<String> _bins = widget.ex.kind == ExKind.sort ? widget.ex.f[0].split(',') : const [];
  late final Map<String, int> _home = {
    if (widget.ex.kind == ExKind.sort)
      for (var b = 0; b < widget.ex.f[1].split(';').length; b++)
        for (final w in widget.ex.f[1].split(';')[b].split(',')) w.trim(): b,
  };
  late final List<String> _words = _home.keys.toList()..shuffle(_r);
  String? _pick;
  final Map<String, int> _sorted = {};
  // write
  bool _wrote = false;

  @override
  void initState() {
    super.initState();
    if (widget.ex.kind == ExKind.table) {
      for (final _ in widget.ex.f[1].split(';')) {
        _cells.add(TextEditingController());
      }
    }
    if (widget.ex.kind == ExKind.listen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _say());
    }
  }

  @override
  void dispose() {
    _field.dispose();
    for (final c in _cells) {
      c.dispose();
    }
    super.dispose();
  }

  void _say() => App.I.say(widget.ex.plain, force: true);

  List<String> _makeOptions() {
    final e = widget.ex;
    switch (e.kind) {
      case ExKind.choose:
        return [e.gap.$2, ...e.f[1].split(',').map((s) => s.trim())]..shuffle(_r);
      case ExKind.pair:
        return [e.f[0], e.f[1]]..shuffle(_r);
      case ExKind.why:
        final others = widget.book.decrees.where((d) => d.id != widget.decree.id).toList();
        others.sort((a, b) => (a.tier - widget.decree.tier).abs().compareTo((b.tier - widget.decree.tier).abs()));
        final near = others.take(6).toList()..shuffle(_r);
        return [widget.decree.name, ...near.take(2).map((d) => d.name)]..shuffle(_r);
      default:
        return const [];
    }
  }

  List<String> _tiles() {
    if (widget.ex.kind != ExKind.build) return const [];
    final words = widget.ex.f[0].split(' ').where((w) => w.isNotEmpty).toList();
    final shuffled = List.of(words);
    for (var k = 0; k < 6; k++) {
      shuffled.shuffle(_r);
      if (shuffled.join(' ') != words.join(' ')) break;
    }
    return shuffled;
  }

  String get _answer {
    final e = widget.ex;
    return switch (e.kind) {
      ExKind.fill || ExKind.listen || ExKind.choose => e.gap.$2,
      ExKind.fix => e.f[1],
      ExKind.change => e.f[2],
      ExKind.build => e.f[0],
      ExKind.pair => e.f[0],
      ExKind.why => widget.decree.name,
      ExKind.table => [for (final c in e.f[1].split(';')) c.replaceFirst('=', ': ')].join(' · '),
      ExKind.match => [for (final p in _pairs) '${p.$1} — ${p.$2}'].join(' · '),
      ExKind.sort => [
        for (var b = 0; b < _bins.length; b++)
          '${_bins[b]}: ${[for (final w in _home.entries)
            if (w.value == b) w.key].join(', ')}',
      ].join(' · '),
      ExKind.write => e.f[1],
    };
  }

  void _judge(bool right) {
    App.I.haptic(Buzz.light);
    App.I.sfx(right ? 'quill' : 'wrong', right ? 1 : 0.6);
    // a first miss on something typed gets a second try; the answer comes after the second
    if (!right && !_secondTry && _typed) {
      setState(() {
        _secondTry = true;
        _verdict = null;
        _shown = '';
      });
      return;
    }
    setState(() {
      _verdict = right;
      _shown = _answer;
    });
  }

  bool get _typed => const {ExKind.fill, ExKind.listen, ExKind.change, ExKind.fix}.contains(widget.ex.kind);

  void _check() {
    final e = widget.ex;
    switch (e.kind) {
      case ExKind.fill || ExKind.listen:
        if (_field.text.trim().isEmpty) return;
        _judge(norm(_field.text) == norm(e.gap.$2));
      case ExKind.change:
        if (_field.text.trim().isEmpty) return;
        _judge(norm(_field.text) == norm(e.f[2]));
      case ExKind.fix:
        if (_tapped == null || _field.text.trim().isEmpty) return;
        // the word with the braces is the one to tap, even when it is glued to another (n’{y}, Donne-{me});
        // the answer may be the right word alone or the whole tapped word mended
        final token = _tokens[_tapped!];
        final mended = token.replaceAll(RegExp(r'\{.+?\}'), e.f[1]).replaceAll(RegExp(r'[.,!?;:]+$'), '');
        final typed = norm(_field.text);
        _judge(token.contains('{') && (typed == norm(e.f[1]) || typed == norm(mended)));
      case ExKind.build:
        if (_placed.length < _pool.length) return;
        _judge(norm([for (final i in _placed) _pool[i]].join(' ')) == norm(e.f[0]));
      case ExKind.table:
        final cells = e.f[1].split(';');
        var ok = true;
        for (var i = 0; i < cells.length; i++) {
          if (norm(_cells[i].text) != norm(cells[i].split('=')[1])) ok = false;
        }
        _judge(ok);
      default:
    }
  }

  late final List<String> _tokens = widget.ex.kind == ExKind.fix
      ? widget.ex.f[0].split(' ').where((w) => w.isNotEmpty).toList()
      : const [];

  void _next() => widget.onDone(_verdict ?? false, firstTry: !_secondTry);

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final e = widget.ex;
    final done = _verdict != null;
    final Widget task = switch (e.kind) {
      ExKind.fill || ExKind.listen => _gapTask(context),
      ExKind.choose => _gapChoose(context),
      ExKind.build => _buildTask(context),
      ExKind.fix => _fixTask(context),
      ExKind.change => _changeTask(context),
      ExKind.match => _matchTask(context),
      ExKind.sort => _sortTask(context),
      ExKind.table => _tableTask(context),
      ExKind.pair || ExKind.why => _optionsTask(context),
      ExKind.write => _writeTask(context),
    };
    final needsCheck =
        !done &&
        const {ExKind.fill, ExKind.listen, ExKind.change, ExKind.fix, ExKind.build, ExKind.table}.contains(e.kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Label(instruction(e.kind)),
        const SizedBox(height: 14),
        Expanded(child: SingleChildScrollView(child: task)),
        if (_secondTry && !done)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${tr('Belum tepat. Petunjuk', 'Not yet. A hint', 'Aún no. Una pista', 'Pas encore. Un indice', 'Noch nicht. Ein Hinweis', 'Ainda não. Uma dica')}: ${widget.decree.rule}',
              style: T.body(15, pal.muted),
            ),
          ),
        if (done)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CodexIcon(_verdict! ? Glyph.waxCheck : Glyph.crossMark, size: 18, color: _verdict! ? pal.good : pal.bad),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _verdict!
                          ? tr('Benar.', 'Right.', 'Correcto.', 'Juste.', 'Richtig.', 'Certo.')
                          : '${tr('Jawabannya', 'The answer', 'La respuesta', 'La réponse', 'Die Antwort', 'A resposta')}: $_shown',
                      style: T.body(16.5, _verdict! ? pal.good : pal.bad, w: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (needsCheck)
          InkButton(tr('Periksa', 'Check', 'Comprobar', 'Vérifier', 'Prüfen', 'Conferir'), onTap: _check)
        else if (done)
          InkButton(tr('Lanjut', 'Next', 'Seguir', 'Suite', 'Weiter', 'Seguir'), onTap: _next),
      ],
    );
  }

  /// the letters of the kingdom's language under a field, typed where its cursor is
  Widget _keys(TextEditingController field) {
    if (_verdict != null || App.I.kingdom.letters.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: LetterKeys(App.I.kingdom.letters, onTap: (c) => setState(() => typeInto(field, c))),
    );
  }

  Widget _input({String? hint}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      _field1(hint: hint),
      _keys(_field),
    ],
  );

  Widget _field1({String? hint}) {
    final pal = Look.of(context).pal;
    return TextField(
      controller: _field,
      autofocus: true,
      enabled: _verdict == null,
      autocorrect: false,
      enableSuggestions: false,
      textCapitalization: TextCapitalization.none,
      onSubmitted: (_) => _check(),
      style: T.display(24, pal.ink),
      cursorColor: pal.ink,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: T.body(16, pal.muted),
        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: pal.ink, width: 1.5)),
        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Look.of(context).accent, width: 2)),
      ),
    );
  }

  Widget _gapSentence(BuildContext context, {String? base}) {
    final pal = Look.of(context).pal;
    final (a, _, b) = widget.ex.gap;
    return Text.rich(
      TextSpan(
        style: T.display(26, pal.ink, height: 1.5),
        children: [
          TextSpan(text: a),
          const TextSpan(text: '_____'),
          if (base != null) TextSpan(text: ' ($base)', style: T.body(18, pal.muted)),
          TextSpan(text: b),
        ],
      ),
    );
  }

  Widget _gapTask(BuildContext context) {
    final pal = Look.of(context).pal;
    final listen = widget.ex.kind == ExKind.listen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (listen)
          Align(
            alignment: Alignment.centerLeft,
            child: Press(
              onTap: _say,
              label: tr(
                'Dengar lagi',
                'Listen again',
                'Escuchar otra vez',
                'Réécouter',
                'Nochmal hören',
                'Ouvir de novo',
              ),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: pal.ink, width: 1.5),
                ),
                child: Center(child: CodexIcon(Glyph.horn, size: 22, color: pal.ink)),
              ),
            ),
          ),
        if (listen) const SizedBox(height: 14),
        _gapSentence(context, base: listen ? null : widget.ex.f[1]),
        const SizedBox(height: 18),
        _input(),
      ],
    );
  }

  Widget _gapChoose(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _gapSentence(context),
        const SizedBox(height: 18),
        ..._optionButtons(context, (o) => o == widget.ex.gap.$2),
      ],
    );
  }

  List<Widget> _optionButtons(BuildContext context, bool Function(String) isRight) {
    final pal = Look.of(context).pal;
    return [
      for (final o in _options)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Press(
            onTap: _verdict != null
                ? null
                : () {
                    _picked = o;
                    _judge(isRight(o));
                  },
            child: Container(
              constraints: const BoxConstraints(minHeight: 54),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: _verdict != null && isRight(o) ? pal.field : Colors.transparent,
                border: Border.all(
                  color: _verdict == null ? pal.ink : (isRight(o) ? pal.good : (o == _picked ? pal.bad : pal.line)),
                  width: _verdict != null && (isRight(o) || o == _picked) ? 2.2 : 1.5,
                ),
                borderRadius: BorderRadius.circular(Rad.folio),
              ),
              child: Text(o, style: T.body(17.5, pal.ink, w: FontWeight.w500)),
            ),
          ),
        ),
    ];
  }

  String? _picked;

  Widget _optionsTask(BuildContext context) {
    final pal = Look.of(context).pal;
    final e = widget.ex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (e.kind == ExKind.why) ...[
          Text(e.plain, style: T.display(25, pal.ink, height: 1.5)),
          const SizedBox(height: 18),
        ],
        ..._optionButtons(context, (o) => e.kind == ExKind.why ? o == widget.decree.name : o == e.f[0]),
      ],
    );
  }

  Widget _chip(String text, {VoidCallback? onTap, bool on = false, Color? edge}) {
    final pal = Look.of(context).pal;
    return Press(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: on ? pal.deep : pal.field,
          border: Border.all(color: edge ?? (on ? Look.of(context).accent : pal.line), width: on ? 2 : 1.2),
          borderRadius: BorderRadius.circular(Rad.folio),
        ),
        child: Text(text, style: T.body(17, pal.ink, w: FontWeight.w500)),
      ),
    );
  }

  Widget _buildTask(BuildContext context) {
    final pal = Look.of(context).pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: pal.ink, width: 1.5)),
          ),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final i in _placed)
                _chip(_pool[i], onTap: _verdict != null ? null : () => setState(() => _placed.remove(i))),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < _pool.length; i++)
              if (!_placed.contains(i))
                _chip(_pool[i], onTap: _verdict != null ? null : () => setState(() => _placed.add(i))),
          ],
        ),
      ],
    );
  }

  Widget _fixTask(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < _tokens.length; i++)
              _chip(
                _tokens[i].replaceAll(RegExp(r'[{}]'), ''),
                on: _tapped == i,
                onTap: _verdict != null ? null : () => setState(() => _tapped = i),
              ),
          ],
        ),
        const SizedBox(height: 18),
        if (_tapped != null)
          _input(
            hint: tr(
              'Kata yang benar',
              'The right word',
              'La palabra correcta',
              'Le bon mot',
              'Das richtige Wort',
              'A palavra certa',
            ),
          ),
      ],
    );
  }

  Widget _changeTask(BuildContext context) {
    final pal = Look.of(context).pal;
    final e = widget.ex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(e.f[0], style: T.display(25, pal.ink, height: 1.5)),
        const SizedBox(height: 6),
        Text('→ ${changeName(e.f[1])}', style: T.body(16, pal.muted, w: FontWeight.w600)),
        const SizedBox(height: 14),
        _input(),
      ],
    );
  }

  Widget _matchTask(BuildContext context) {
    final pal = Look.of(context).pal;
    void tapRight(String r) {
      if (_left == null || _verdict != null) return;
      final ok = _pairs[_left!].$2 == r;
      if (!ok) {
        _slipped = true;
        App.I.haptic(Buzz.light);
        App.I.sfx('wrong', 0.5);
        setState(() => _left = null);
        return;
      }
      setState(() {
        _matched[_left!] = r;
        _left = null;
      });
      if (_matched.length == _pairs.length) _judge(!_slipped);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < _pairs.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _chip(
                    _pairs[i].$1,
                    on: _left == i,
                    edge: _matched.containsKey(i) ? pal.good : null,
                    onTap: _matched.containsKey(i) || _verdict != null ? null : () => setState(() => _left = i),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final r in _rights)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _chip(
                    r,
                    edge: _matched.containsValue(r) ? pal.good : null,
                    onTap: _matched.containsValue(r) ? null : () => tapRight(r),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sortTask(BuildContext context) {
    final pal = Look.of(context).pal;
    void drop(int b) {
      if (_pick == null || _verdict != null) return;
      setState(() {
        _sorted[_pick!] = b;
        _pick = null;
      });
      if (_sorted.length == _home.length) {
        _judge(_sorted.entries.every((e) => _home[e.key] == e.value));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final w in _words)
              if (!_sorted.containsKey(w)) _chip(w, on: _pick == w, onTap: () => setState(() => _pick = w)),
          ],
        ),
        const SizedBox(height: 16),
        for (var b = 0; b < _bins.length; b++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Press(
              onTap: () => drop(b),
              label: _bins[b],
              child: Container(
                constraints: const BoxConstraints(minHeight: 64),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  border: Border.all(color: _pick != null ? Look.of(context).accent : pal.line, width: 1.5),
                  borderRadius: BorderRadius.circular(Rad.frame),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_bins[b], style: T.label(pal.muted)),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final e in _sorted.entries)
                          if (e.value == b)
                            Text(
                              e.key,
                              style: T.body(
                                16,
                                _verdict == null ? pal.ink : (_home[e.key] == b ? pal.good : pal.bad),
                                w: FontWeight.w600,
                              ),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _tableTask(BuildContext context) {
    final pal = Look.of(context).pal;
    final cells = widget.ex.f[1].split(';');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.ex.f[0], style: T.display(25, pal.ink)),
        const SizedBox(height: 8),
        for (var i = 0; i < cells.length; i++)
          Row(
            children: [
              SizedBox(width: 110, child: Text(cells[i].split('=')[0], style: T.body(17, pal.muted))),
              Expanded(
                child: TextField(
                  controller: _cells[i],
                  autofocus: i == 0,
                  onTap: () => _active = i,
                  onChanged: (_) => _active = i,
                  enabled: _verdict == null,
                  autocorrect: false,
                  enableSuggestions: false,
                  style: T.body(19, pal.ink),
                  textInputAction: i == cells.length - 1 ? TextInputAction.done : TextInputAction.next,
                  onSubmitted: i == cells.length - 1 ? (_) => _check() : null,
                  decoration: InputDecoration(
                    isDense: true,
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: pal.line)),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Look.of(context).accent, width: 2),
                    ),
                  ),
                ),
              ),
            ],
          ),
        if (_cells.isNotEmpty) _keys(_cells[_active.clamp(0, _cells.length - 1)]),
      ],
    );
  }

  Widget _writeTask(BuildContext context) {
    final pal = Look.of(context).pal;
    final need = widget.ex.f[0];
    final has = hasForm(_field.text, need);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr(
            'Pakai bentuk ini',
            'Use this form',
            'Usa esta forma',
            'Utilise cette forme',
            'Benutze diese Form',
            'Use esta forma',
          ),
          style: T.body(15, pal.muted),
        ),
        Text(need, style: T.display(26, pal.ink)),
        const SizedBox(height: 12),
        TextField(
          controller: _field,
          autofocus: true,
          enabled: !_wrote,
          maxLines: 3,
          minLines: 2,
          onChanged: (_) => setState(() {}),
          style: T.body(19, pal.ink),
          decoration: InputDecoration(
            border: OutlineInputBorder(borderSide: BorderSide(color: pal.ink)),
            hintText: tr('Kalimatmu…', 'Your sentence…', 'Tu frase…', 'Ta phrase…', 'Dein Satz…', 'Sua frase…'),
          ),
        ),
        if (!_wrote) _keys(_field),
        const SizedBox(height: 12),
        if (!_wrote)
          InkButton(
            tr('Bandingkan', 'Compare', 'Comparar', 'Comparer', 'Vergleichen', 'Comparar'),
            onTap: has ? () => setState(() => _wrote = true) : null,
          )
        else if (_verdict == null) ...[
          Text(
            tr('Contoh', 'An example', 'Un ejemplo', 'Un exemple', 'Ein Beispiel', 'Um exemplo'),
            style: T.body(15, pal.muted),
          ),
          Text(widget.ex.f[1], style: T.display(22, pal.ink)),
          const SizedBox(height: 12),
          Text(
            tr(
              'Apakah kalimatmu memakai hukumnya dengan benar?',
              'Does your sentence follow the law?',
              '¿Tu frase sigue la ley?',
              'Ta phrase suit-elle la loi ?',
              'Folgt dein Satz dem Gesetz?',
              'Sua frase segue a lei?',
            ),
            style: T.body(16.5, pal.ink, w: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: InkButton(tr('Ya', 'Yes', 'Sí', 'Oui', 'Ja', 'Sim'), onTap: () => _judge(true))),
              const SizedBox(width: 8),
              Expanded(
                child: InkButton(
                  tr('Belum', 'Not quite', 'Todavía no', 'Pas tout à fait', 'Noch nicht', 'Ainda não'),
                  outline: true,
                  onTap: () => _judge(false),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
