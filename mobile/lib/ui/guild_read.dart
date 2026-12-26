/// Balai Baca (Reading wing): tiered CEFR passages with interactive tap-for-gloss tokens respecting clash/via,
/// offline word pronunciation, comprehension questions, and FSRS-6 scheduling.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/lang.dart';
import '../data/guild.dart';
import '../engine/fsrs.dart';
import '../engine/guild_engine.dart';
import 'guild.dart' show GuildCoverStat, GuildWingCover;
import 'icons.dart';
import 'surfaces.dart';
import 'theme.dart';
import 'widgets.dart';

class GuildReadPage extends StatefulWidget {
  final GuildBook? book;
  final String? initialUnitId;
  const GuildReadPage({super.key, this.book, this.initialUnitId});

  @override
  State<GuildReadPage> createState() => _GuildReadPageState();
}

class _GuildReadPageState extends State<GuildReadPage> {
  GuildBook? _book;
  int _tier = 0;
  ReadUnit? _active;
  ReadGloss? _selectedGloss;
  int _glossPeeks = 0;
  int _qIdx = 0;
  int _right = 0;
  bool _answered = false;
  bool _lastOk = false;
  String? _picked;
  bool _done = false;
  int _lastXp = 0;
  List<String> _options = const [];

  @override
  void initState() {
    super.initState();
    _tier = App.I.engine.rank;
    _init();
  }

  Future<void> _init() async {
    final b = widget.book ?? await GuildLoader.load(App.I.realm);
    if (!mounted) return;
    setState(() {
      _book = b;
      if (widget.initialUnitId != null) {
        for (final u in b.read) {
          if (u.id == widget.initialUnitId) {
            _openUnit(u);
            break;
          }
        }
      }
    });
  }

  void _openUnit(ReadUnit u) {
    _tier = u.tier;
    _active = u;
    _selectedGloss = null;
    _glossPeeks = 0;
    _qIdx = 0;
    _right = 0;
    _answered = false;
    _picked = null;
    _done = false;
    _prepOptions();
  }

  void _prepOptions() {
    final u = _active;
    if (u == null || _qIdx >= u.questions.length) return;
    final q = u.questions[_qIdx];
    _options = [q.answer, ...q.wrongs]..shuffle(Random(u.id.hashCode + _qIdx));
  }

  ReadUnit? _nextUnitAfter(ReadUnit current, GuildBook book, App app) {
    final list = book.readFor(current.tier, banner: app.banner);
    final i = list.indexWhere((x) => x.id == current.id);
    if (i >= 0 && i + 1 < list.length) return list[i + 1];
    return null;
  }

  void _pickOption(String opt) {
    final u = _active;
    if (u == null || _answered) return;
    _picked = opt;
    final ok = opt == u.questions[_qIdx].answer;
    App.I.sfx(ok ? 'tap' : 'wrong');
    App.I.haptic(ok ? Buzz.light : Buzz.tap);
    setState(() {
      _answered = true;
      _lastOk = ok;
      if (ok) _right++;
    });
  }

  void _nextQuestion() {
    final u = _active;
    final book = _book;
    if (u == null || book == null) return;
    if (_qIdx + 1 < u.questions.length) {
      setState(() {
        _qIdx++;
        _answered = false;
        _picked = null;
        _prepOptions();
      });
      return;
    }
    final app = App.I;
    final ratio = u.questions.isEmpty ? 0.0 : _right / u.questions.length;
    final grade = ratio >= 1.0 && _glossPeeks <= 2 ? Fsrs.good : (ratio >= 0.5 ? Fsrs.hard : Fsrs.again);
    final rating = GuildEngine(app.store, book, clock: app.engine.now).rate(u.id, GuildWing.read, u.tier, grade);
    app.game.recordGuild('read', score: ratio * 100, xp: rating.xp);
    app.sfx(grade == Fsrs.again ? 'wrong' : 'seal');
    app.changed();
    setState(() {
      _done = true;
      _lastXp = rating.xp;
    });
  }

  List<InlineSpan> _buildPassageSpans(BuildContext context, Look look, ReadUnit u) {
    final pal = look.pal;
    final re = RegExp(r'\[([^\[\]]+)\]');
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final m in re.allMatches(u.passage)) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: u.passage.substring(cursor, m.start)));
      }
      final token = m.group(1)!;
      final g = u.glossOf(token);
      final selected = _selectedGloss?.word == token;
      final meaning = g?.meaning ?? '';
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Semantics(
            button: true,
            label: meaning.isEmpty ? token : '$token: $meaning',
            child: GestureDetector(
              onTap: () {
                App.I.say(token, force: true);
                setState(() {
                  if (_selectedGloss?.word != token) _glossPeeks++;
                  _selectedGloss = g ?? ReadGloss(token, const {});
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                decoration: selected
                    ? BoxDecoration(
                        color: pal.gold.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(Rad.sharp),
                      )
                    : null,
                child: Text(
                  token,
                  style: T.body(17, look.accent, w: FontWeight.w600).copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: pal.gold,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      cursor = m.end;
    }
    if (cursor < u.passage.length) {
      spans.add(TextSpan(text: u.passage.substring(cursor)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) {
        final app = App.I;
        final look = Look.of(context);
        final pal = look.pal;
        final book = _book;

        return PopScope(
          canPop: _active == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _active != null) {
              setState(() {
                _active = null;
                _picked = null;
                _selectedGloss = null;
              });
            }
          },
          child: Leaf(
            cover: book != null && _active == null,
            padding: (book != null && _active == null)
                ? EdgeInsets.zero
                : const EdgeInsets.fromLTRB(24, 16, 24, 16),
            child: book == null
                ? Center(
                    child: Text(
                      tr('Memuat…', 'Loading…', 'Cargando…', 'Chargement…', 'Laden…', 'Carregando…'),
                      style: T.body(16, pal.muted),
                    ),
                  )
                : (_active == null
                    ? _buildList(context, app, look, book)
                    : _buildDesk(context, app, look, book, _active!)),
          ),
        );
      },
    );
  }

  Widget _buildList(BuildContext context, App app, Look look, GuildBook book) {
    final pal = look.pal;
    final eng = GuildEngine(app.store, book, clock: app.engine.now);
    final maxOpen = min(app.engine.rank + 1, GuildEngine.maxRank);
    if (_tier > maxOpen) _tier = maxOpen;
    final units = book.readFor(_tier, banner: app.banner);
    final tierDue = units.where((u) => eng.isDue(u.id)).length;
    final tierSolid = units.where((u) => eng.solid(u.id)).length;
    final nextUnit = units.isEmpty
        ? null
        : units.firstWhere(
            (u) => eng.isDue(u.id),
            orElse: () => units.firstWhere((u) => !eng.solid(u.id), orElse: () => units.first),
          );

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        GuildWingCover(
          scene: 'study',
          art: 'guild-read',
          title: tr('Balai Baca', 'Reading Hall', 'Sala de lectura', 'Salle de lecture', 'Lesehalle', 'Sala de Leitura'),
          subtitle: '${app.kingdom.name} · ${app.kingdom.language}',
          stats: [
            GuildCoverStat(
              'books',
              '$tierDue',
              tr('menunggu', 'due', 'pendientes', 'à revoir', 'fällig', 'pendentes'),
            ),
            GuildCoverStat(
              'aegis',
              '$tierSolid/${units.length}',
              tr('kukuh', 'solid', 'firmes', 'ancrés', 'gefestigt', 'firmes'),
            ),
            GuildCoverStat(
              'crown',
              rankNames[_tier],
              tr('tingkat', 'tier', 'nivel', 'rang', 'Stufe', 'nível'),
            ),
          ],
          onBack: () => Navigator.of(context).pop(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (nextUnit != null) ...[
                InkButton(
                  tr(
                    'Mulai / Lanjut Unit →',
                    'Start / Continue Unit →',
                    'Iniciar / Seguir unidad →',
                    'Commencer / Continuer →',
                    'Einheit starten / fortsetzen →',
                    'Iniciar / Continuar unidade →',
                  ),
                  onTap: () => setState(() => _openUnit(nextUnit)),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  Expanded(
                    child: ChapterLabel(
                      tr('Daftar unit', 'Unit list', 'Lista de unidades', 'Liste des unités', 'Einheiten', 'Lista de unidades'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  TierPickerPill(
                    tier: _tier,
                    maxUnlocked: maxOpen,
                    prefix: tr('Tingkat', 'Tier', 'Nivel', 'Rang', 'Stufe', 'Nível'),
                    onChanged: (t) => setState(() => _tier = t),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final u in units)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FolioCard(
                    strong: eng.isDue(u.id),
                    accentEdge: eng.solid(u.id) ? pal.good : (eng.isDue(u.id) ? look.accent : null),
                    onTap: () => setState(() => _openUnit(u)),
                    child: Row(
                      children: [
                        CodexIcon(Glyph.tome, size: 22, color: look.accent),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u.title, style: T.body(16, pal.ink, w: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text('${u.questions.length} ${tr('soal', 'questions', 'preguntas', 'questions', 'Fragen', 'perguntas')}', style: T.body(13.5, pal.muted)),
                            ],
                          ),
                        ),
                        if (eng.solid(u.id)) CodexIcon(Glyph.waxCheck, size: 18, color: pal.good),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDesk(BuildContext context, App app, Look look, GuildBook book, ReadUnit u) {
    final pal = look.pal;
    final nextUnit = _nextUnitAfter(u, book, app);

    if (_done) {
      return LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: Space.xl),
                  const Center(child: WaxSealStamp(size: 64)),
                  const SizedBox(height: Space.md),
                  Text(u.title, textAlign: TextAlign.center, style: T.display(26, pal.ink)),
                  const SizedBox(height: Space.xs),
                  Text('$_right / ${u.questions.length} · +$_lastXp XP', textAlign: TextAlign.center, style: T.numeric(18, pal.good, w: FontWeight.w700)),
                  const Spacer(),
                  const SizedBox(height: Space.md),
                  if (nextUnit != null) ...[
                    InkButton(
                      tr('Unit Berikutnya', 'Next Unit', 'Siguiente unidad', 'Unité suivante', 'Nächste Einheit', 'Próxima unidade'),
                      onTap: () => setState(() => _openUnit(nextUnit)),
                    ),
                    const SizedBox(height: Space.xs),
                  ],
                  InkButton(
                    tr('Kembali ke Daftar', 'Back to Units', 'Volver a la lista', 'Retour à la liste', 'Zurück zur Liste', 'Voltar à lista'),
                    outline: nextUnit != null,
                    onTap: () => setState(() {
                      _active = null;
                      _picked = null;
                      _selectedGloss = null;
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final q = u.questions[_qIdx];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Press(
                onTap: () => setState(() {
                  _active = null;
                  _picked = null;
                  _selectedGloss = null;
                }),
                label: tr('Kembali', 'Back', 'Volver', 'Retour', 'Zurück', 'Voltar'),
                child: SizedBox(width: 48, height: 48, child: Icon(Icons.arrow_back, color: pal.ink)),
              ),
              Expanded(child: Text(u.title, style: T.display(22, pal.ink), maxLines: 1, overflow: TextOverflow.ellipsis)),
              Text('${_qIdx + 1}/${u.questions.length}', style: T.numeric(14, pal.muted)),
            ],
          ),
          const SizedBox(height: Space.xs),
          Bar((_qIdx + 1) / max(1, u.questions.length)),
          const SizedBox(height: Space.sm),
          FolioCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('KETUK KATA BERGARIS BAWAH UNTUK ARTI', 'TAP UNDERLINED WORDS FOR GLOSS', 'TOCA PALABRAS SUBRAYADAS', 'TOUCHE LES MOTS SOULIGNÉS', 'TIPPE UNTERSTRICHENE WÖRTER AN', 'TOQUE AS PALAVRAS SUBLINHADAS'),
                  style: T.smallCaps(12, pal.muted),
                ),
                const SizedBox(height: Space.sm),
                Text.rich(
                  TextSpan(
                    style: T.body(17, pal.ink, height: 1.55),
                    children: _buildPassageSpans(context, look, u),
                  ),
                ),
              ],
            ),
          ),
          if (_selectedGloss != null) ...[
            const SizedBox(height: Space.sm),
            VellumBanner(
              tint: pal.gold,
              child: Row(
                children: [
                  Press(
                    onTap: () => App.I.say(_selectedGloss!.word, force: true),
                    label: _selectedGloss!.word,
                    child: SizedBox(width: 48, height: 48, child: Center(child: CodexIcon(Glyph.horn, size: 20, color: pal.goldInk))),
                  ),
                  Expanded(
                    child: Text(
                      '${_selectedGloss!.word} — ${_selectedGloss!.meaning}',
                      style: T.body(15, pal.ink, w: FontWeight.w600),
                    ),
                  ),
                  Press(
                    onTap: () => setState(() => _selectedGloss = null),
                    label: tr('Tutup', 'Close', 'Cerrar', 'Fermer', 'Schließen', 'Fechar'),
                    child: SizedBox(width: 48, height: 48, child: Icon(Icons.close, size: 20, color: pal.muted)),
                  ),
                ],
              ),
            ),
          ],
          const CodexDivider(vertical: Space.md),
          Text(q.stem, style: T.display(21, pal.ink)),
          const SizedBox(height: Space.sm),
          for (final opt in _options)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.xs),
              child: FolioCard(
                strong: _answered && (opt == q.answer || opt == _picked),
                accentEdge: _answered
                    ? (opt == q.answer ? pal.good : (opt == _picked ? pal.bad : null))
                    : null,
                onTap: _answered ? null : () => _pickOption(opt),
                child: Row(
                  children: [
                    Expanded(child: Text(opt, style: T.body(16, pal.ink))),
                    if (_answered && opt == q.answer)
                      CodexIcon(Glyph.waxCheck, size: 18, color: pal.good)
                    else if (_answered && opt == _picked && opt != q.answer)
                      CodexIcon(Glyph.crossMark, size: 18, color: pal.bad),
                  ],
                ),
              ),
            ),
          if (_answered) ...[
            const SizedBox(height: Space.xs),
            StatusRibbon(
              text: _lastOk ? tr('Tepat!', 'Correct!', '¡Correcto!', 'Exact !', 'Richtig!', 'Correto!') : q.answer,
              color: _lastOk ? pal.good : pal.bad,
              icon: _lastOk ? Glyph.waxCheck : Glyph.crossMark,
            ),
            const SizedBox(height: Space.md),
            InkButton(
              _qIdx + 1 < u.questions.length
                  ? tr('Lanjut', 'Next', 'Siguiente', 'Suivant', 'Weiter', 'Próxima')
                  : tr('Selesai', 'Finish', 'Terminar', 'Terminer', 'Abschließen', 'Concluir'),
              onTap: _nextQuestion,
            ),
          ],
        ],
      ),
    );
  }
}
