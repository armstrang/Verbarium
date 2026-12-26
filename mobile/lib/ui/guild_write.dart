/// Balai Tulis (Writing wing): kingdom LetterKeys + live Layer-1 objective checks (length, required keywords,
/// anti-prompt-copy) paired with Layer-2 model answer & 3-item localized rubric checklist + FSRS-6 scheduling.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/lang.dart';
import '../data/guild.dart';
import '../engine/fsrs.dart';
import '../engine/guild_engine.dart';
import '../engine/writing_check.dart';
import 'guild.dart' show GuildCoverStat, GuildWingCover;
import 'icons.dart';
import 'surfaces.dart';
import 'theme.dart';
import 'widgets.dart';

class GuildWritePage extends StatefulWidget {
  final GuildBook? book;
  final String? initialUnitId;
  const GuildWritePage({super.key, this.book, this.initialUnitId});

  @override
  State<GuildWritePage> createState() => _GuildWritePageState();
}

class _GuildWritePageState extends State<GuildWritePage> {
  GuildBook? _book;
  int _tier = 0;
  WriteUnit? _active;
  final TextEditingController _ctrl = TextEditingController();
  bool _layer2Open = false;
  List<bool> _checks = [false, false, false];
  bool _done = false;
  int _lastXp = 0;
  int _lastGrade = Fsrs.good;

  @override
  void initState() {
    super.initState();
    _tier = App.I.engine.rank;
    _ctrl.addListener(_onText);
    _init();
  }

  void _onText() {
    if (mounted) setState(() {});
  }

  Future<void> _init() async {
    final b = widget.book ?? await GuildLoader.load(App.I.realm);
    if (!mounted) return;
    setState(() {
      _book = b;
      if (widget.initialUnitId != null) {
        for (final u in b.write) {
          if (u.id == widget.initialUnitId) {
            _openUnit(u);
            break;
          }
        }
      }
    });
  }

  void _openUnit(WriteUnit u) {
    _tier = u.tier;
    _active = u;
    _ctrl.clear();
    _layer2Open = false;
    _checks = [false, false, false];
    _done = false;
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onText);
    _ctrl.dispose();
    super.dispose();
  }

  WriteUnit? _nextUnitAfter(WriteUnit current, GuildBook book, App app) {
    final list = book.writeFor(current.tier, banner: app.banner);
    final i = list.indexWhere((x) => x.id == current.id);
    if (i >= 0 && i + 1 < list.length) return list[i + 1];
    return null;
  }

  void _submitGrade(WriteLayer1 l1) {
    final u = _active;
    final book = _book;
    if (u == null || book == null) return;
    final app = App.I;
    final g = WritingCheck.gradeLayer2(l1, _checks);
    final rating = GuildEngine(app.store, book, clock: app.engine.now).rate(u.id, GuildWing.write, u.tier, g.fsrsGrade, xpOverride: g.xp);
    final pct = g.fsrsGrade >= Fsrs.good ? 95.0 : (g.fsrsGrade == Fsrs.hard ? 75.0 : 45.0);
    app.game.recordGuild('write', score: pct, xp: rating.xp);
    app.sfx(g.fsrsGrade == Fsrs.again ? 'wrong' : 'seal');
    app.haptic(g.fsrsGrade == Fsrs.again ? Buzz.light : Buzz.medium);
    app.changed();
    setState(() {
      _done = true;
      _lastXp = rating.xp;
      _lastGrade = g.fsrsGrade;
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
            if (!didPop && _active != null) setState(() => _active = null);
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
    final units = book.writeFor(_tier, banner: app.banner);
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
          art: 'guild-write',
          title: tr('Balai Tulis', 'Writing Hall', 'Sala de escritura', 'Salle d’écriture', 'Schreibhalle', 'Sala de Escrita'),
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
                        CodexIcon(Glyph.quill, size: 22, color: look.accent),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${u.rule.minWords}–${u.rule.maxWords} ${tr('kata', 'words', 'palabras', 'mots', 'Wörter', 'palavras')}', style: T.smallCaps(12, pal.muted)),
                              const SizedBox(height: 2),
                              Text(u.title, style: T.body(16, pal.ink, w: FontWeight.w700)),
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

  Widget _buildDesk(BuildContext context, App app, Look look, GuildBook book, WriteUnit u) {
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
                  Text(
                    '+$_lastXp XP · ${_lastGrade >= Fsrs.good ? 'Good' : (_lastGrade == Fsrs.hard ? 'Hard' : 'Again')}',
                    textAlign: TextAlign.center,
                    style: T.numeric(18, _lastGrade == Fsrs.again ? pal.bad : pal.good, w: FontWeight.w700),
                  ),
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
                    onTap: () => setState(() => _active = null),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final l1 = WritingCheck.checkLayer1(_ctrl.text, u.rule, prompt: u.prompt);
    final rubric = u.rubric;
    if (_checks.length != rubric.length) {
      _checks = List<bool>.filled(rubric.length, false);
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Press(
                onTap: () => setState(() => _active = null),
                label: tr('Kembali', 'Back', 'Volver', 'Retour', 'Zurück', 'Voltar'),
                child: SizedBox(width: 48, height: 48, child: Icon(Icons.arrow_back, color: pal.ink)),
              ),
              Expanded(child: Text(u.title, style: T.display(22, pal.ink), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ),
          const SizedBox(height: Space.sm),
          FolioCard(
            child: Text(u.prompt, style: T.body(15.5, pal.ink, height: 1.45)),
          ),
          const SizedBox(height: Space.md),
          FolioCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _ctrl,
                  minLines: 4,
                  maxLines: 8,
                  readOnly: _layer2Open,
                  style: T.body(16, pal.ink, height: 1.45),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: tr('Tulis jawabanmu di sini…', 'Draft your response here…', 'Redacta tu respuesta aquí…', 'Rédige ta réponse ici…', 'Entwurf hier schreiben…', 'Escreva sua resposta aqui…'),
                    hintStyle: T.body(15, pal.muted),
                  ),
                ),
                const CodexDivider(vertical: Space.xs),
                Row(
                  children: [
                    Text(
                      '${l1.words} / ${u.rule.minWords}–${u.rule.maxWords}',
                      style: T.numeric(13.5, l1.lengthOk ? pal.good : pal.muted, w: FontWeight.w700),
                    ),
                    if (!l1.antiCopyOk) ...[
                      const SizedBox(width: Space.xs),
                      Flexible(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: StatusRibbon(
                            text: tr(
                              'Jangan menyalin soal',
                              'Do not copy prompt',
                              'No copies la consigna',
                              'Ne recopie pas la consigne',
                              'Nicht abschreiben',
                              'Não copie o enunciado',
                            ),
                            color: pal.bad,
                            icon: Glyph.crossMark,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: Space.xxs),
                Bar((l1.words / max(1, u.rule.minWords)).clamp(0.0, 1.0)),
                const SizedBox(height: Space.xs),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final kw in l1.keywords)
                      StatusRibbon(
                        text: kw.label,
                        color: kw.met ? pal.good : pal.muted,
                        icon: kw.met ? Glyph.waxCheck : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (!_layer2Open && app.kingdom.letters.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            LetterKeys(app.kingdom.letters, onTap: (c) => typeInto(_ctrl, c)),
          ],
          const SizedBox(height: Space.md),
          if (!_layer2Open) ...[
            if (!l1.passed)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.xs),
                child: Text(
                  !l1.antiCopyOk
                      ? tr(
                          'Tulis dengan kalimatmu sendiri sebelum membandingkan model.',
                          'Write in your own words before comparing with the model.',
                          'Escribe con tus propias palabras antes de comparar.',
                          'Rédige avec tes propres mots avant de comparer.',
                          'Schreibe eigene Sätze, bevor du mit dem Muster vergleichst.',
                          'Escreva com suas próprias palavras antes de comparar.',
                        )
                      : !l1.lengthOk
                      ? tr(
                          'Capai rentang ${u.rule.minWords}–${u.rule.maxWords} kata untuk membuka contoh model.',
                          'Reach ${u.rule.minWords}–${u.rule.maxWords} words to unlock the model.',
                          'Alcanza ${u.rule.minWords}–${u.rule.maxWords} palabras para ver el modelo.',
                          'Atteins ${u.rule.minWords}–${u.rule.maxWords} mots pour voir le modèle.',
                          'Erreiche ${u.rule.minWords}–${u.rule.maxWords} Wörter für das Musterbeispiel.',
                          'Alcance ${u.rule.minWords}–${u.rule.maxWords} palavras para liberar o modelo.',
                        )
                      : tr(
                          'Sertakan semua kata kunci sasaran di atas terlebih dahulu.',
                          'Include all required keywords above to unlock the model.',
                          'Incluye todas las palabras clave requeridas arriba.',
                          'Inclus tous les mots-clés requis ci-dessus.',
                          'Verwende zuerst alle oben genannten Schlüsselwörter.',
                          'Inclua todas as palavras-chave obrigatórias acima.',
                        ),
                  style: T.body(13.5, pal.muted),
                ),
              ),
            InkButton(
              tr('Periksa & Bandingkan Model', 'Check & Compare Model', 'Comprobar con modelo', 'Vérifier et comparer', 'Prüfen & vergleichen', 'Verificar com o modelo'),
              onTap: l1.passed ? () => setState(() => _layer2Open = true) : null,
            ),
          ] else ...[
            Builder(
              builder: (_) {
                final diag = WritingCheck.diagnose(_ctrl.text, kingdom: app.realm, tier: u.tier);
                return FolioCard(
                  accentEdge: diag.hints.isEmpty ? pal.good : pal.gold,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            tr('DIAGNOSTIK GAYA', 'STYLE COACH', 'GUÍA DE ESTILO', 'COACH DE STYLE', 'STILPRÜFUNG', 'GUIA DE ESTILO'),
                            style: T.smallCaps(12.5, diag.hints.isEmpty ? pal.good : pal.goldInk),
                          ),
                          const Spacer(),
                          Text(
                            '${diag.styleScore}/100',
                            style: T.numeric(13.5, diag.hints.isEmpty ? pal.good : pal.goldInk, w: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.xxs),
                      if (diag.hints.isEmpty)
                        Text(
                          tr(
                            'Ejaan, tanda baca, variasi kata, dan alur kalimat sudah rapi.',
                            'Mechanics, punctuation, word variety, and flow look clean.',
                            'Ortografía, puntuación, variedad léxica y flujo muy limpios.',
                            'Orthographe, ponctuation, variété lexicale et fluidité impeccables.',
                            'Rechtschreibung, Zeichensetzung, Wortvielfalt und Fluss sind sauber.',
                            'Ortografia, pontuação, variedade lexical e fluidez bem limpas.',
                          ),
                          style: T.body(14, pal.good),
                        )
                      else
                        for (final h in diag.hints.take(3))
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text('• ${_hintText(h)}', style: T.body(14, pal.ink, height: 1.35)),
                          ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: Space.sm),
            FolioCard(
              strong: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('CONTOH MODEL', 'MODEL EXAMPLE', 'MODELO DE REFERENCIA', 'MODÈLE DE RÉFÉRENCE', 'MUSTERBEISPIEL', 'EXEMPLO MODELO'), style: T.smallCaps(12.5, pal.goldInk)),
                  const SizedBox(height: Space.xs),
                  Text(u.model, style: T.body(15.5, pal.ink, height: 1.45)),
                ],
              ),
            ),
            const SizedBox(height: Space.md),
            Text(tr('CEKLIS RUBRIK (CENTANG YANG TERPENUHI)', 'RUBRIC CHECKLIST', 'RÚBRICA DE EVALUACIÓN', 'GRILLE D’ÉVALUATION', 'BEWERTUNGSLISTE', 'RUBRICA DE AVALIAÇÃO'), style: T.smallCaps(12.5, pal.muted)),
            const SizedBox(height: Space.xs),
            for (var i = 0; i < rubric.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.xs),
                child: Semantics(
                  checked: _checks[i],
                  label: rubric[i],
                  child: FolioCard(
                    onTap: () => setState(() => _checks[i] = !_checks[i]),
                    accentEdge: _checks[i] ? pal.good : null,
                    child: Row(
                      children: [
                        CodexIcon(_checks[i] ? Glyph.waxCheck : Glyph.ringOpen, size: 18, color: _checks[i] ? pal.good : pal.muted),
                        const SizedBox(width: Space.sm),
                        Expanded(child: Text(rubric[i], style: T.body(15, pal.ink))),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: Space.sm),
            Row(
              children: [
                Expanded(
                  child: InkButton(
                    tr('Sunting Ulang', 'Edit Draft', 'Editar', 'Modifier', 'Bearbeiten', 'Editar'),
                    outline: true,
                    onTap: () => setState(() => _layer2Open = false),
                  ),
                ),
                const SizedBox(width: Space.xs),
                Expanded(
                  child: InkButton(
                    tr('Simpan Nilai', 'Record Grade', 'Guardar', 'Valider', 'Speichern', 'Salvar'),
                    onTap: () => _submitGrade(l1),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _hintText(WriteHint h) => switch (h.code) {
    'cap_start' => tr(
      'Mulai kalimat pertama dengan huruf kapital.',
      'Start the opening sentence with a capital letter.',
      'Empieza la primera oración con mayúscula.',
      'Commence la première phrase par une majuscule.',
      'Beginne den ersten Satz mit einem Großbuchstaben.',
      'Comece a primeira frase com letra maiúscula.',
    ),
    'end_punct' => tr(
      'Akhiri paragraf dengan tanda titik, tanya, atau seru.',
      'End your draft with a period, question mark, or exclamation mark.',
      'Termina el texto con punto, signo de interrogación o exclamación.',
      'Termine ton texte par un point, un point d’interrogation ou d’exclamation.',
      'Beende den Text mit Punkt, Frage- oder Ausrufezeichen.',
      'Termine o texto com ponto final, interrogação ou exclamação.',
    ),
    'dup_word' => tr(
      'Ada kata berulang berurutan: “${h.detail}”.',
      'Repeated consecutive word detected: “${h.detail}”.',
      'Palabra repetida seguida: «${h.detail}».',
      'Mot répété de suite : « ${h.detail} ».',
      'Doppeltes Wort hintereinander: „${h.detail}“.',
      'Palavra repetida em seguida: “${h.detail}”.',
    ),
    'low_variety' => tr(
      'Variasikan kosakata agar kalimat tidak terlalu berulang.',
      'Vary your vocabulary to avoid repeating the same words.',
      'Varía el vocabulario para no repetir las mismas palabras.',
      'Varie ton vocabulaire pour éviter les répétitions.',
      'Variiere deinen Wortschatz, um Wiederholungen zu vermeiden.',
      'Varie o vocabulário para evitar repetições.',
    ),
    'add_connector' => tr(
      'Tambahkan kata penghubung wacana (${h.detail}).',
      'Add a discourse connector (${h.detail}) to strengthen cohesion.',
      'Añade un conector discursivo (${h.detail}) para dar cohesión.',
      'Ajoute un connecteur logique (${h.detail}) pour renforcer la cohésion.',
      'Nutze einen Konnektor (${h.detail}) für klareren Satzbau.',
      'Use um conector discursivo (${h.detail}) para melhorar a coesão.',
    ),
    'en_cap_i' => tr(
      'Kata ganti “I” dalam bahasa Inggris selalu ditulis kapital.',
      'Always capitalize the pronoun “I” in English.',
      'Escribe siempre “I” en mayúscula en inglés.',
      'Le pronom « I » prend toujours une majuscule en anglais.',
      'Das Pronomen „I“ wird im Englischen immer großgeschrieben.',
      'O pronome “I” em inglês é sempre maiúsculo.',
    ),
    'en_sv_agree' => tr(
      'Periksa kesesuaian subjek-verba (pertimbangkan “${h.detail}”).',
      'Check subject-verb agreement (consider “${h.detail}”).',
      'Revisa la concordancia sujeto-verbo (prueba “${h.detail}”).',
      'Vérifie l’accord sujet-verbe (pense à « ${h.detail} »).',
      'Prüfe die Subjekt-Verb-Kongruenz (evtl. „${h.detail}“).',
      'Revise a concordância sujeito-verbo (considere “${h.detail}”).',
    ),
    'diacritic' => tr(
      'Perhatikan tanda diakritik: ${h.detail}.',
      'Check accent/diacritic spelling: ${h.detail}.',
      'Cuida la tilde/ortografía: ${h.detail}.',
      'Vérifie l’accent : ${h.detail}.',
      'Achte auf Umlaut/Schreibung: ${h.detail}.',
      'Atenção ao acento: ${h.detail}.',
    ),
    'de_nouns' => tr(
      'Ingat: semua kata benda dalam bahasa Jerman diawali huruf kapital.',
      'Remember: all German nouns must be capitalized.',
      'Recuerda: todos los sustantivos alemanes llevan mayúscula.',
      'Rappel : tous les noms allemands prennent une majuscule.',
      'Denke daran: Alle Nomen im Deutschen werden großgeschrieben.',
      'Lembre-se: todos os substantivos em alemão levam maiúscula.',
    ),
    _ => h.detail,
  };
}
