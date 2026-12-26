/// Balai Dengar (Listening wing): offline TTS narration with speed toggle, gap dictation (with kingdom LetterKeys),
/// comprehension questions, and FSRS-6 scheduling.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/lang.dart';
import '../app/native.dart';
import '../data/guild.dart';
import '../engine/fsrs.dart';
import '../engine/guild_engine.dart';
import 'guild.dart' show GuildCoverStat, GuildWingCover;
import 'icons.dart';
import 'surfaces.dart';
import 'theme.dart';
import 'widgets.dart';

class GuildListenPage extends StatefulWidget {
  final GuildBook? book;
  final String? initialUnitId;
  const GuildListenPage({super.key, this.book, this.initialUnitId});

  @override
  State<GuildListenPage> createState() => _GuildListenPageState();
}

class _GuildListenPageState extends State<GuildListenPage> {
  GuildBook? _book;
  int _tier = 0;
  ListenUnit? _active;
  int _idx = 0;
  int _right = 0;
  int _replays = 0;
  bool _slow = false;
  bool _nolang = false;
  bool _answered = false;
  bool _lastOk = false;
  String? _pickedOption;
  bool _done = false;
  int _lastXp = 0;
  List<String> _options = const [];
  final TextEditingController _ctrl = TextEditingController();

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
        for (final u in b.listen) {
          if (u.id == widget.initialUnitId) {
            _openUnit(u);
            break;
          }
        }
      }
    });
  }

  @override
  void dispose() {
    if (_replays > 0) Native.speakStop();
    _ctrl.dispose();
    super.dispose();
  }

  void _openUnit(ListenUnit u) {
    if (_replays > 0) Native.speakStop();
    _tier = u.tier;
    _active = u;
    _idx = 0;
    _right = 0;
    _replays = 0;
    _nolang = false;
    _answered = false;
    _pickedOption = null;
    _done = false;
    _ctrl.clear();
    _prepOptions();
  }

  void _prepOptions() {
    final u = _active;
    if (u == null || _idx >= u.exs.length) return;
    final ex = u.exs[_idx];
    if (ex.kind == ListenExKind.choose) {
      _options = [ex.answer, ...ex.wrongs]..shuffle(Random(u.id.hashCode + _idx));
    } else {
      _options = const [];
    }
  }

  ListenUnit? _nextUnitAfter(ListenUnit current, GuildBook book, App app) {
    if (current.id.startsWith('_drill_')) return null;
    final list = book.listenFor(current.tier, banner: app.banner);
    final i = list.indexWhere((x) => x.id == current.id);
    if (i >= 0 && i + 1 < list.length) return list[i + 1];
    return null;
  }

  void _startQuickDictationDrill(App app) {
    final seed = app.engine.now() ~/ 1000;
    final words = GuildDrillGenerator.pickDictationWords(app.deck, max(1, app.engine.rank + 1), 3, seed);
    if (words.isEmpty) return;
    final exs = <ListenEx>[
      for (final w in words)
        ListenEx.fill(
          w.sentence.replaceFirst('___', '[${w.answer(app.british)}]'),
          w.answer(app.british),
          w.gloss,
        ),
    ];
    final firstFull = exs.first.prompt.replaceAll('[', '').replaceAll(']', '');
    final unit = ListenUnit(
      id: '_drill_listen_$seed',
      tier: min(GuildEngine.maxRank, app.engine.rank),
      banner: 'both',
      slowRate: 0.85,
      normalRate: 1.0,
      titles: {
        'id': 'Dikte Cepat dari Deck',
        'en': 'Quick Deck Dictation',
        'es': 'Dictado rápido del mazo',
        'fr': 'Dictée rapide du jeu',
        'de': 'Schnelldiktat aus Stapel',
        'pt': 'Ditado rápido do baralho',
      },
      audio: firstFull,
      exs: exs,
      notes: const {},
    );
    setState(() => _openUnit(unit));
  }

  String _currentAudio(ListenUnit u) {
    if (u.id.startsWith('_drill_') && _idx < u.exs.length) {
      return u.exs[_idx].prompt.replaceAll('[', '').replaceAll(']', '');
    }
    return u.audio;
  }

  Future<void> _playAudio(double rate) async {
    final u = _active;
    if (u == null) return;
    setState(() => _replays++);
    final res = await App.I.speak(_currentAudio(u), force: true, rate: rate);
    if (!mounted) return;
    if (res == 'nolang') setState(() => _nolang = true);
  }

  void _submitFill() {
    final u = _active;
    if (u == null || _answered) return;
    final ex = u.exs[_idx];
    final typed = _ctrl.text.trim().toLowerCase().replaceAll('’', "'");
    final expected = ex.answer.trim().toLowerCase().replaceAll('’', "'");
    final ok = typed == expected;
    _finishItem(ok);
  }

  void _submitChoice(String opt) {
    final u = _active;
    if (u == null || _answered) return;
    _pickedOption = opt;
    final ok = opt == u.exs[_idx].answer;
    _finishItem(ok);
  }

  void _finishItem(bool ok) {
    App.I.sfx(ok ? 'tap' : 'wrong');
    App.I.haptic(ok ? Buzz.light : Buzz.tap);
    setState(() {
      _answered = true;
      _lastOk = ok;
      if (ok) _right++;
    });
  }

  void _nextStep() {
    final u = _active;
    final book = _book;
    if (u == null || book == null) return;
    if (_idx + 1 < u.exs.length) {
      setState(() {
        _idx++;
        _answered = false;
        _pickedOption = null;
        if (u.id.startsWith('_drill_')) _replays = 0;
        _ctrl.clear();
        _prepOptions();
      });
      return;
    }
    final app = App.I;
    final ratio = u.exs.isEmpty ? 0.0 : _right / u.exs.length;
    final grade = ratio >= 1.0 && _replays <= 2 ? Fsrs.good : (ratio >= 0.5 ? Fsrs.hard : Fsrs.again);
    if (u.id.startsWith('_drill_')) {
      app.sfx(grade == Fsrs.again ? 'wrong' : 'seal');
      setState(() {
        _done = true;
        _lastXp = 0;
      });
      return;
    }
    final rating = GuildEngine(app.store, book, clock: app.engine.now).rate(u.id, GuildWing.listen, u.tier, grade);
    final speedSig = _replays <= 2 ? 90.0 : 65.0;
    app.game.recordGuild('listen', score: ratio * 100, xp: rating.xp, speed: speedSig);
    app.sfx(grade == Fsrs.again ? 'wrong' : 'seal');
    app.changed();
    setState(() {
      _done = true;
      _lastXp = rating.xp;
    });
  }

  void _exitDesk() {
    if (_replays > 0) Native.speakStop();
    setState(() {
      _active = null;
      _pickedOption = null;
    });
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
            if (!didPop && _active != null) _exitDesk();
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
    final units = book.listenFor(_tier, banner: app.banner);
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
          art: 'guild-listen',
          title: tr('Balai Dengar', 'Listening Hall', 'Sala de escucha', 'Salle d’écoute', 'Hörhalle', 'Sala de Escuta'),
          subtitle: '${app.kingdom.name} · ${app.voice}',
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
                        CodexIcon(Glyph.horn, size: 22, color: look.accent),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u.title, style: T.body(16, pal.ink, w: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text('${u.exs.length} ${tr('butir', 'items', 'ítems', 'épreuves', 'Aufgaben', 'itens')}', style: T.body(13.5, pal.muted)),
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

  Widget _buildDesk(BuildContext context, App app, Look look, GuildBook book, ListenUnit u) {
    final pal = look.pal;
    final isDrill = u.id.startsWith('_drill_');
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
                  Text(
                    isDrill
                        ? '$_right / ${u.exs.length} · ${tr('Latihan bebas', 'Free drill', 'Práctica libre', 'Exercice libre', 'Freie Übung', 'Treino livre')}'
                        : '$_right / ${u.exs.length} · +$_lastXp XP',
                    textAlign: TextAlign.center,
                    style: T.numeric(18, pal.good, w: FontWeight.w700),
                  ),
                  const SizedBox(height: Space.md),
                  if (u.note.isNotEmpty) VellumBanner(tint: pal.gold, child: Text(u.note, style: T.body(15, pal.ink))),
                  const Spacer(),
                  const SizedBox(height: Space.md),
                  if (isDrill) ...[
                    InkButton(
                      tr('Dikte Acak Lagi', 'Another Random Dictation', 'Otro dictado rápido', 'Autre dictée rapide', 'Weiteres Schnelldiktat', 'Outro ditado rápido'),
                      onTap: () => _startQuickDictationDrill(app),
                    ),
                    const SizedBox(height: Space.xs),
                  ] else if (nextUnit != null) ...[
                    InkButton(
                      tr('Unit Berikutnya', 'Next Unit', 'Siguiente unidad', 'Unité suivante', 'Nächste Einheit', 'Próxima unidade'),
                      onTap: () => setState(() => _openUnit(nextUnit)),
                    ),
                    const SizedBox(height: Space.xs),
                  ],
                  InkButton(
                    tr('Kembali ke Daftar', 'Back to Units', 'Volver a la lista', 'Retour à la liste', 'Zurück zur Liste', 'Voltar à lista'),
                    outline: isDrill || nextUnit != null,
                    onTap: _exitDesk,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final ex = u.exs[_idx];
    final rate = _slow ? u.slowRate : u.normalRate;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Press(
                onTap: _exitDesk,
                label: tr('Kembali', 'Back', 'Volver', 'Retour', 'Zurück', 'Voltar'),
                child: SizedBox(width: 48, height: 48, child: Icon(Icons.arrow_back, color: pal.ink)),
              ),
              Expanded(child: Text(u.title, style: T.display(22, pal.ink), maxLines: 1, overflow: TextOverflow.ellipsis)),
              Text('${_idx + 1}/${u.exs.length}', style: T.numeric(14, pal.muted)),
            ],
          ),
          const SizedBox(height: Space.xs),
          Bar((_idx + 1) / max(1, u.exs.length)),
          const SizedBox(height: Space.sm),
          if (_nolang) ...[
            VellumBanner(
              tint: pal.goldInk,
              child: Text('${tr('Suara luring', 'Offline voice', 'Voz sin red', 'Voix hors ligne', 'Offline-Stimme', 'Voz off-line')} (${app.voice}) — ${_currentAudio(u)}', style: T.body(14, pal.ink)),
            ),
            const SizedBox(height: Space.sm),
          ],
          FolioCard(
            strong: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('PUTAR AUDIO', 'PLAY AUDIO', 'REPRODUCIR AUDIO', 'LIRE L’AUDIO', 'AUDIO ABSPIELEN', 'TOCAR ÁUDIO'),
                        style: T.smallCaps(13, pal.muted),
                      ),
                    ),
                    Press(
                      onTap: () => setState(() => _slow = !_slow),
                      label: '$rate×',
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                        child: Center(
                          child: Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _slow ? look.accent : pal.bg,
                              borderRadius: BorderRadius.circular(Rad.folio),
                              border: Border.all(color: _slow ? look.accent : pal.borderStrong),
                            ),
                            child: Text(
                              '$rate×',
                              style: T.numeric(13, _slow ? pal.onAccent : pal.ink, w: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: Space.xs),
                    Text('×$_replays', style: T.numeric(13, pal.muted)),
                  ],
                ),
                const SizedBox(height: Space.sm),
                InkButton(
                  '${tr('Putar Audio', 'Play Audio', 'Reproducir audio', 'Lire l’audio', 'Audio abspielen', 'Tocar áudio')} ($rate×)',
                  onTap: () => _playAudio(rate),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.md),
          if (ex.kind == ListenExKind.fill) ...[
            Builder(builder: (_) {
              final (before, _, after) = ex.gap;
              return FolioCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(tr('DIKTE CELAH', 'FILL THE GAP', 'COMPLETA EL HUECO', 'DICTÉE À TROUS', 'LÜCKENDIKTAT', 'DITADO COM LACUNA'), style: T.smallCaps(13, pal.muted)),
                    const SizedBox(height: Space.xs),
                    Text('${before}_____$after (${ex.hint})', style: T.display(23, pal.ink, height: 1.4)),
                    const SizedBox(height: Space.md),
                    TextField(
                      controller: _ctrl,
                      enabled: !_answered,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) {
                        if (!_answered) _submitFill();
                      },
                      style: T.body(18, pal.ink),
                      decoration: InputDecoration(
                        hintText: tr('Ketik kata yang kamu dengar…', 'Type what you heard…', 'Escribe la palabra oída…', 'Tape le mot entendu…', 'Gehörtes Wort eingeben…', 'Digite o termo ouvido…'),
                        hintStyle: T.body(15, pal.muted),
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: pal.borderStrong, width: 1.5)),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: look.accent, width: 2)),
                      ),
                    ),
                    if (!_answered && app.kingdom.letters.isNotEmpty) ...[
                      const SizedBox(height: Space.sm),
                      LetterKeys(app.kingdom.letters, onTap: (c) => typeInto(_ctrl, c)),
                    ],
                  ],
                ),
              );
            }),
            const SizedBox(height: Space.md),
            if (!_answered)
              InkButton(tr('Periksa', 'Check', 'Comprobar', 'Vérifier', 'Prüfen', 'Verificar'), onTap: _submitFill),
          ] else ...[
            Text(ex.prompt, style: T.display(22, pal.ink)),
            const SizedBox(height: Space.sm),
            for (final opt in _options)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.xs),
                child: FolioCard(
                  strong: _answered && (opt == ex.answer || opt == _pickedOption),
                  accentEdge: _answered
                      ? (opt == ex.answer ? pal.good : (opt == _pickedOption ? pal.bad : null))
                      : null,
                  onTap: _answered ? null : () => _submitChoice(opt),
                  child: Row(
                    children: [
                      Expanded(child: Text(opt, style: T.body(16, pal.ink))),
                      if (_answered && opt == ex.answer)
                        CodexIcon(Glyph.waxCheck, size: 18, color: pal.good)
                      else if (_answered && opt == _pickedOption && opt != ex.answer)
                        CodexIcon(Glyph.crossMark, size: 18, color: pal.bad),
                    ],
                  ),
                ),
              ),
          ],
          if (_answered) ...[
            const SizedBox(height: Space.sm),
            StatusRibbon(
              text: _lastOk
                  ? tr('Tepat!', 'Correct!', '¡Correcto!', 'Exact !', 'Richtig!', 'Correto!')
                  : '${tr('Jawaban benar:', 'Answer:', 'Respuesta:', 'Réponse :', 'Antwort:', 'Resposta:')} ${ex.answer}',
              color: _lastOk ? pal.good : pal.bad,
              icon: _lastOk ? Glyph.waxCheck : Glyph.crossMark,
            ),
            const SizedBox(height: Space.md),
            InkButton(
              _idx + 1 < u.exs.length
                  ? tr('Lanjut', 'Next', 'Siguiente', 'Suivant', 'Weiter', 'Próxima')
                  : tr('Selesai', 'Finish', 'Terminar', 'Terminer', 'Abschließen', 'Concluir'),
              onTap: _nextStep,
            ),
          ],
        ],
      ),
    );
  }
}
