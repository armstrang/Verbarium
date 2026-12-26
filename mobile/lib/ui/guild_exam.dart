/// Balai Ujian (Exam Hall): kingdom-matched Quick Checks (10m) and Full Simulations (25m) assembling
/// live items from Deck vocabulary, LawBook grammar, Reading passages, Listening TTS, and Writing prompts.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/lang.dart';
import '../app/native.dart';
import '../data/guild.dart';
import '../data/law.dart';
import '../engine/guild_engine.dart';
import '../engine/writing_check.dart';
import 'chronicle.dart' show dateText;
import 'guild.dart' show GuildCoverStat, GuildWingCover, guildExamLabel;
import 'icons.dart';
import 'surfaces.dart';
import 'theme.dart';
import 'widgets.dart';

class GuildExamPage extends StatefulWidget {
  final GuildBook? book;
  final LawBook? lawBook;
  const GuildExamPage({super.key, this.book, this.lawBook});

  @override
  State<GuildExamPage> createState() => _GuildExamPageState();
}

enum _ExamItemType { vocab, law, read, listen, write, speak }

class _ExamItem {
  final _ExamItemType type;
  final String sectionLabel;
  final String prompt;
  final String? audio;
  final String? hint;
  final String answer;
  final List<String> options; // empty => typed/open
  final WriteRule? writeRule;

  const _ExamItem({
    required this.type,
    required this.sectionLabel,
    required this.prompt,
    this.audio,
    this.hint,
    required this.answer,
    this.options = const [],
    this.writeRule,
  });
}

class _GuildExamPageState extends State<GuildExamPage> {
  GuildBook? _book;
  LawBook? _law;
  ExamBlueprint? _active;
  List<_ExamItem> _items = const [];
  int _idx = 0;
  Timer? _clock;
  int _secondsLeft = 0;
  bool _answered = false;
  bool _lastOk = false;
  String? _pickedOption;
  bool _finished = false;

  final Map<String, int> _okBySkill = {'v': 0, 'l': 0, 'r': 0, 'w': 0, 's': 0};
  final Map<String, int> _totBySkill = {'v': 0, 'l': 0, 'r': 0, 'w': 0, 's': 0};
  final TextEditingController _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_onText);
    _init();
  }

  void _onText() {
    if (mounted && _active != null && !_finished && _idx < _items.length && _items[_idx].type == _ExamItemType.write) {
      setState(() {});
    }
  }

  Future<void> _init() async {
    final app = App.I;
    final b = widget.book ?? await GuildLoader.load(app.realm);
    final l = widget.lawBook ?? await LawBook.load(app.realm);
    if (!mounted) return;
    setState(() {
      _book = b;
      _law = l;
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    Native.speakStop();
    _ctrl.removeListener(_onText);
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _confirmAbort(BuildContext context) async {
    final ok = await confirm(
      context,
      title: tr('Akhiri Ujian?', 'Leave Exam?', '¿Salir del examen?', 'Quitter l’examen ?', 'Prüfung abbrechen?', 'Sair do exame?'),
      text: tr(
        'Kemajuan ujian yang sedang berjalan tidak akan disimpan jika kamu keluar sekarang.',
        'Progress from this timed exam will be lost if you leave before finishing.',
        'El progreso del examen en curso se perderá si sales ahora.',
        'La progression de cette épreuve en cours sera perdue si tu quittes maintenant.',
        'Der Fortschritt dieser laufenden Prüfung geht verloren, wenn du jetzt abbrichst.',
        'O progresso do exame em andamento será perdido se você sair agora.',
      ),
      yes: tr('Keluar Ujian', 'Leave', 'Salir', 'Quitter', 'Abbrechen', 'Sair'),
    );
    if (!ok || !mounted) return;
    _clock?.cancel();
    Native.speakStop();
    setState(() {
      _active = null;
      _pickedOption = null;
    });
  }

  void _startExam(ExamBlueprint bp) {
    final app = App.I;
    final book = _book!;
    final law = _law!;
    final rank = max(1, app.engine.rank);
    final seed = DateTime.now().millisecondsSinceEpoch % 10000;
    final items = <_ExamItem>[];

    for (final sec in bp.sections) {
      switch (sec.wing) {
        case 'vocab':
          for (final w in GuildDrillGenerator.pickVocabCloze(app.deck, rank, sec.count, seed)) {
            final ans = w.answer(app.british);
            items.add(
              _ExamItem(
                type: _ExamItemType.vocab,
                sectionLabel: sec.label,
                prompt: w.sentence.replaceAll('___', '_____'),
                hint: w.gloss,
                answer: ans,
              ),
            );
          }
        case 'law':
          for (final (d, ex) in GuildDrillGenerator.pickLawItems(law, app.engine.rank, sec.count, seed + 5)) {
            if (ex.kind == ExKind.choose) {
              final (pre, ans, post) = ex.gap;
              final wrongs = [for (final s in ex.f[1].split(',')) s.trim()];
              items.add(
                _ExamItem(
                  type: _ExamItemType.law,
                  sectionLabel: sec.label,
                  prompt: '${d.name}\n${pre}_____$post',
                  answer: ans,
                  options: ([ans, ...wrongs]..shuffle(Random(seed + items.length))),
                ),
              );
            } else if (ex.kind == ExKind.fill || ex.kind == ExKind.listen) {
              final (pre, ans, post) = ex.gap;
              items.add(
                _ExamItem(
                  type: _ExamItemType.law,
                  sectionLabel: sec.label,
                  prompt: '${d.name}\n${pre}_____$post',
                  hint: ex.f.length > 1 ? ex.f[1] : d.rule,
                  answer: ans,
                ),
              );
            } else if (ex.kind == ExKind.fix) {
              final raw = ex.f[0];
              final ans = ex.f[1].trim();
              items.add(
                _ExamItem(
                  type: _ExamItemType.law,
                  sectionLabel: sec.label,
                  prompt: '${d.name}\n$raw',
                  hint: tr('Ketik kata perbaikan yang benar', 'Type the corrected word', 'Escribe la corrección', 'Saisis la correction', 'Korrektur eingeben', 'Digite a correção'),
                  answer: ans,
                ),
              );
            }
          }
        case 'read':
          final reads = [
            for (var t = 0; t <= min(GuildEngine.maxRank, app.engine.rank + 1); t++)
              ...book.readFor(t, banner: app.banner),
          ]..shuffle(Random(seed + 11));
          for (final ru in reads) {
            for (final q in ru.questions) {
              if (items.where((i) => i.type == _ExamItemType.read).length >= sec.count) break;
              items.add(
                _ExamItem(
                  type: _ExamItemType.read,
                  sectionLabel: sec.label,
                  prompt: '${ru.plainPassage}\n\n${q.stem}',
                  answer: q.answer,
                  options: ([q.answer, ...q.wrongs]..shuffle(Random(seed + items.length))),
                ),
              );
            }
          }
        case 'listen':
          final lis = [
            for (var t = 0; t <= min(GuildEngine.maxRank, app.engine.rank + 1); t++)
              ...book.listenFor(t, banner: app.banner),
          ]..shuffle(Random(seed + 19));
          for (final lu in lis) {
            for (final ex in lu.exs) {
              if (items.where((i) => i.type == _ExamItemType.listen).length >= sec.count) break;
              if (ex.kind == ListenExKind.choose) {
                items.add(
                  _ExamItem(
                    type: _ExamItemType.listen,
                    sectionLabel: sec.label,
                    prompt: ex.prompt,
                    audio: lu.audio,
                    answer: ex.answer,
                    options: ([ex.answer, ...ex.wrongs]..shuffle(Random(seed + items.length))),
                  ),
                );
              } else {
                final (pre, ans, post) = ex.gap;
                items.add(
                  _ExamItem(
                    type: _ExamItemType.listen,
                    sectionLabel: sec.label,
                    prompt: '${pre}_____$post',
                    audio: lu.audio,
                    hint: ex.hint,
                    answer: ans,
                  ),
                );
              }
            }
          }
        case 'write':
          final wr = [
            for (var t = 0; t <= min(GuildEngine.maxRank, app.engine.rank + 1); t++)
              ...book.writeFor(t, banner: app.banner),
          ]..shuffle(Random(seed + 23));
          if (wr.isNotEmpty) {
            final wu = wr.first;
            items.add(
              _ExamItem(
                type: _ExamItemType.write,
                sectionLabel: sec.label,
                prompt: wu.prompt,
                answer: wu.model,
                writeRule: wu.rule,
              ),
            );
          }
        case 'speak':
          final sp = [
            for (var t = 0; t <= min(GuildEngine.maxRank, app.engine.rank + 1); t++)
              ...book.speakFor(t, banner: app.banner),
          ]..shuffle(Random(seed + 29));
          if (sp.isNotEmpty) {
            final su = sp.first;
            items.add(
              _ExamItem(
                type: _ExamItemType.speak,
                sectionLabel: sec.label,
                prompt: '${su.prompt}\n\n“${su.say}”',
                audio: su.say,
                answer: su.say,
              ),
            );
          }
      }
    }

    _okBySkill.updateAll((_, _) => 0);
    _totBySkill.updateAll((_, _) => 0);
    _clock?.cancel();
    setState(() {
      _active = bp;
      _items = items;
      _idx = 0;
      _answered = false;
      _pickedOption = null;
      _finished = false;
      _secondsLeft = bp.minutes * 60;
      _ctrl.clear();
    });
    _clock = Timer.periodic(const Duration(seconds: 1), (_) { // a clock, not motion
      if (!mounted || _finished) return;
      if (_secondsLeft <= 1) {
        _finishExam();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  String _skillBucket(_ExamItemType t) => switch (t) {
    _ExamItemType.vocab || _ExamItemType.law => 'v',
    _ExamItemType.listen => 'l',
    _ExamItemType.read => 'r',
    _ExamItemType.write => 'w',
    _ExamItemType.speak => 's',
  };

  void _recordAnswer(bool ok) {
    final item = _items[_idx];
    final k = _skillBucket(item.type);
    _totBySkill[k] = (_totBySkill[k] ?? 0) + 1;
    if (ok) _okBySkill[k] = (_okBySkill[k] ?? 0) + 1;
    App.I.sfx(ok ? 'tap' : 'wrong');
    setState(() {
      _answered = true;
      _lastOk = ok;
    });
  }

  void _submitTyped() {
    if (_answered) return;
    final item = _items[_idx];
    if (item.type == _ExamItemType.write && item.writeRule != null) {
      final l1 = WritingCheck.checkLayer1(_ctrl.text, item.writeRule!, prompt: item.prompt);
      _recordAnswer(l1.passed);
      return;
    }
    final typed = _ctrl.text.trim().toLowerCase().replaceAll('’', "'");
    final ans = item.answer.trim().toLowerCase().replaceAll('’', "'");
    _recordAnswer(typed == ans);
  }

  void _nextOrFinish() {
    if (_idx + 1 < _items.length) {
      setState(() {
        _idx++;
        _answered = false;
        _pickedOption = null;
        _ctrl.clear();
      });
    } else {
      _finishExam();
    }
  }

  void _finishExam() {
    _clock?.cancel();
    final bp = _active;
    final book = _book;
    if (bp == null || book == null || _finished) return;

    var okSum = 0;
    var totSum = 0;
    final skillsPct = <String, int>{};
    for (final k in _okBySkill.keys) {
      final t = _totBySkill[k] ?? 0;
      final o = _okBySkill[k] ?? 0;
      okSum += o;
      totSum += t;
      if (t > 0) skillsPct[k] = (100 * o / t).round();
    }
    final score = totSum == 0 ? 0 : (100 * okSum / totSum).round();
    final app = App.I;
    GuildEngine(app.store, book, clock: app.engine.now)
        .recordExam(mode: bp.mode, tier: app.engine.rank, score: score, skills: skillsPct);
    app.game.recordGuild(
      'exam',
      score: score.toDouble(),
      xp: bp.mode == 'full' ? 40 : 20,
      examDone: true,
      examLabel: bp.name,
    );
    app.sfx('victory');
    app.haptic(Buzz.heavy);
    app.changed();
    setState(() => _finished = true);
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
            if (didPop || _active == null) return;
            if (_finished) {
              setState(() {
                _active = null;
                _pickedOption = null;
              });
            } else {
              _confirmAbort(context);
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
                    ? _buildPicker(context, app, look, book)
                    : (_finished ? _buildReport(context, app, look, _active!) : _buildQuestion(context, app, look))),
          ),
        );
      },
    );
  }

  Widget _buildPicker(BuildContext context, App app, Look look, GuildBook book) {
    final pal = look.pal;
    final eng = GuildEngine(app.store, book, clock: app.engine.now);
    final exams = book.examsFor(banner: app.banner);
    final hist = eng.examHistory;
    final latestScore = hist.isEmpty ? '—' : '${hist.last['score']}%';

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        GuildWingCover(
          scene: 'court',
          art: 'journal',
          title: tr('Balai Ujian', 'Exam Hall', 'Sala de examen', 'Salle d’examen', 'Prüfungssaal', 'Sala de Exame'),
          subtitle: '${app.kingdom.name} · ${guildExamLabel(app)}',
          stats: [
            GuildCoverStat(
              'aegis',
              latestScore,
              tr('kesiapan', 'latest', 'último', 'dernier', 'zuletzt', 'último'),
            ),
            GuildCoverStat(
              'crown',
              '${hist.length}',
              tr('selesai', 'done', 'hechos', 'faits', 'fertig', 'feitos'),
            ),
            GuildCoverStat(
              'books',
              '${exams.length}',
              tr('blueprint', 'packs', 'formatos', 'formats', 'Pakete', 'formatos'),
            ),
          ],
          onBack: () => Navigator.of(context).pop(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChapterLabel(
                tr('Format ujian', 'Exam formats', 'Formatos de examen', 'Formats d’examen', 'Prüfungsformate', 'Formatos de exame'),
              ),
              const SizedBox(height: 12),
              for (final bp in exams)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.md),
                  child: FolioCard(
                    strong: bp.mode == 'full',
                    accentEdge: Color(app.kingdom.tint),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('${bp.minutes} MIN · ${bp.totalItems} ITEMS', style: T.smallCaps(12, pal.goldInk)),
                        const SizedBox(height: 4),
                        Text(bp.name, style: T.display(22, pal.ink)),
                        const SizedBox(height: 4),
                        Text(bp.desc, style: T.body(14.5, pal.muted)),
                        const SizedBox(height: Space.sm),
                        VellumBanner(
                          tint: pal.muted,
                          child: Text(bp.disclaimer, style: T.body(13, pal.muted)),
                        ),
                        const SizedBox(height: Space.sm),
                        InkButton(
                          bp.mode == 'quick'
                              ? tr('Mulai Uji Cepat', 'Start Quick Check', 'Iniciar prueba rápida', 'Lancer le test rapide', 'Kurzcheck starten', 'Iniciar teste rápido')
                              : tr('Mulai Simulasi', 'Start Simulation', 'Iniciar simulacro', 'Lancer la simulation', 'Simulation starten', 'Iniciar simulado'),
                          outline: bp.mode == 'quick',
                          onTap: () => _startExam(bp),
                        ),
                      ],
                    ),
                  ),
                ),
              if (hist.isNotEmpty) ...[
                const SizedBox(height: 6),
                ChapterLabel(
                  tr('Riwayat ujian', 'Recent exams', 'Historial', 'Historique', 'Letzte Prüfungen', 'Histórico'),
                ),
                const SizedBox(height: 10),
                for (final h in hist.reversed.take(5))
                  Builder(
                    builder: (_) {
                      final modeRaw = '${h['mode'] ?? ''}'.toLowerCase();
                      final modeLabel = modeRaw == 'full'
                          ? tr('Simulasi Penuh', 'Full Simulation', 'Simulacro completo', 'Simulation complète', 'Gesamtsimulation', 'Simulado completo')
                          : tr('Uji Cepat', 'Quick Check', 'Prueba rápida', 'Test rapide', 'Kurzcheck', 'Teste rápido');
                      final ts = h['t'] is num ? (h['t'] as num).toInt() : null;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: Space.xs),
                        child: FolioCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  ts != null ? '$modeLabel · ${dateText(ts)}' : modeLabel,
                                  style: T.body(14.5, pal.ink, w: FontWeight.w600),
                                ),
                              ),
                              Text('${h['score']}%', style: T.numeric(16, look.accent, w: FontWeight.w700)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuestion(BuildContext context, App app, Look look) {
    final pal = look.pal;
    if (_items.isEmpty) return const SizedBox.shrink();
    final item = _items[_idx.clamp(0, _items.length - 1)];
    final mm = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final ss = (_secondsLeft % 60).toString().padLeft(2, '0');
    final writeL1 = item.type == _ExamItemType.write && item.writeRule != null
        ? WritingCheck.checkLayer1(_ctrl.text, item.writeRule!, prompt: item.prompt)
        : null;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Press(
                onTap: () => _confirmAbort(context),
                label: tr('Keluar', 'Exit', 'Salir', 'Quitter', 'Beenden', 'Sair'),
                child: SizedBox(width: 48, height: 48, child: Icon(Icons.close, color: pal.ink)),
              ),
              Expanded(child: Text('${item.sectionLabel} · ${_idx + 1}/${_items.length}', style: T.smallCaps(12.5, pal.muted))),
              Text('$mm:$ss', style: T.numeric(16, _secondsLeft < 60 ? pal.bad : pal.ink, w: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: Space.sm),
          Bar((_idx + 1) / max(1, _items.length)),
          const SizedBox(height: Space.md),
          if (item.audio != null) ...[
            InkButton(
              tr('Putar Audio Seksi', 'Play Audio', 'Reproducir audio', 'Écouter l’audio', 'Audio abspielen', 'Ouvir áudio'),
              outline: true,
              onTap: () => App.I.speak(item.audio!, force: true, rate: 0.95),
            ),
            const SizedBox(height: Space.sm),
          ],
          FolioCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.prompt, style: T.body(16.5, pal.ink, height: 1.5)),
                if (item.hint != null && item.hint!.isNotEmpty) ...[
                  const SizedBox(height: Space.xs),
                  Text('(${item.hint})', style: T.body(14, pal.muted)),
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.md),
          if (item.type == _ExamItemType.speak) ...[
            InkButton(
              tr('Dengar Contoh Ulang', 'Hear Model', 'Oír modelo', 'Écouter le modèle', 'Beispiel hören', 'Ouvir modelo'),
              outline: true,
              onTap: () => App.I.speak(item.answer, force: true, rate: 0.85),
            ),
            const SizedBox(height: Space.sm),
            if (!_answered)
              Row(
                children: [
                  Expanded(child: InkButton(tr('Belum Lancar', 'Needs Work', 'A mejorar', 'À revoir', 'Unsicher', 'A melhorar'), outline: true, onTap: () => _recordAnswer(false))),
                  const SizedBox(width: Space.xs),
                  Expanded(child: InkButton(tr('Ucapkan Jelas', 'Spoken Clearly', 'Bien dicho', 'Bien prononcé', 'Klar gesagt', 'Falei claro'), onTap: () => _recordAnswer(true))),
                ],
              ),
          ] else if (item.options.isNotEmpty) ...[
            for (final opt in item.options)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.xs),
                child: FolioCard(
                  strong: _answered && (opt == item.answer || opt == _pickedOption),
                  accentEdge: _answered
                      ? (opt == item.answer ? pal.good : (opt == _pickedOption ? pal.bad : null))
                      : null,
                  onTap: _answered
                      ? null
                      : () {
                          _pickedOption = opt;
                          _recordAnswer(opt == item.answer);
                        },
                  child: Row(
                    children: [
                      Expanded(child: Text(opt, style: T.body(15.5, pal.ink))),
                      if (_answered && opt == item.answer)
                        CodexIcon(Glyph.waxCheck, size: 18, color: pal.good)
                      else if (_answered && opt == _pickedOption && opt != item.answer)
                        CodexIcon(Glyph.crossMark, size: 18, color: pal.bad),
                    ],
                  ),
                ),
              ),
          ] else ...[
            FolioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _ctrl,
                    readOnly: _answered,
                    minLines: item.type == _ExamItemType.write ? 3 : 1,
                    maxLines: item.type == _ExamItemType.write ? 6 : 2,
                    textInputAction: item.type == _ExamItemType.write ? TextInputAction.newline : TextInputAction.done,
                    onSubmitted: item.type == _ExamItemType.write
                        ? null
                        : (_) {
                            if (!_answered) _submitTyped();
                          },
                    style: T.body(17, pal.ink),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: tr('Ketik jawaban…', 'Type answer…', 'Escribe…', 'Saisis…', 'Antwort…', 'Digite…'),
                      hintStyle: T.body(15, pal.muted),
                    ),
                  ),
                  if (writeL1 != null && item.writeRule != null) ...[
                    const CodexDivider(vertical: Space.xs),
                    Row(
                      children: [
                        Text(
                          '${writeL1.words} / ${item.writeRule!.minWords}–${item.writeRule!.maxWords} ${tr('kata', 'words', 'palabras', 'mots', 'Wörter', 'palavras')}',
                          style: T.numeric(13.5, writeL1.lengthOk ? pal.good : pal.muted, w: FontWeight.w700),
                        ),
                        if (!writeL1.antiCopyOk) ...[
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
                    if (writeL1.keywords.isNotEmpty) ...[
                      const SizedBox(height: Space.xs),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final kw in writeL1.keywords)
                            StatusRibbon(
                              text: kw.label,
                              color: kw.met ? pal.good : pal.muted,
                              icon: kw.met ? Glyph.waxCheck : null,
                            ),
                        ],
                      ),
                    ],
                  ],
                ],
              ),
            ),
            if (!_answered && app.kingdom.letters.isNotEmpty) ...[
              const SizedBox(height: Space.sm),
              LetterKeys(app.kingdom.letters, onTap: (c) => typeInto(_ctrl, c)),
            ],
            const SizedBox(height: Space.sm),
            if (!_answered) InkButton(tr('Jawab', 'Submit', 'Enviar', 'Valider', 'Antworten', 'Enviar'), onTap: _submitTyped),
          ],
          if (_answered) ...[
            const SizedBox(height: Space.sm),
            StatusRibbon(
              text: _lastOk
                  ? tr('Tercatat tepat.', 'Recorded right.', 'Registrado bien.', 'Enregistré exact.', 'Richtig vermerkt.', 'Registrado certo.')
                  : '${tr('Kunci:', 'Key:', 'Clave:', 'Corrigé :', 'Lösung:', 'Chave:')} ${item.answer}',
              color: _lastOk ? pal.good : pal.bad,
              icon: _lastOk ? Glyph.waxCheck : Glyph.crossMark,
            ),
            const SizedBox(height: Space.sm),
            InkButton(
              _idx + 1 < _items.length
                  ? tr('Butir Berikutnya', 'Next Item', 'Siguiente', 'Suivant', 'Nächste Aufgabe', 'Próximo item')
                  : tr('Lihat Laporan', 'View Report', 'Ver informe', 'Voir le bilan', 'Auswertung ansehen', 'Ver relatório'),
              onTap: _nextOrFinish,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReport(BuildContext context, App app, Look look, ExamBlueprint bp) {
    final pal = look.pal;
    final tot = _totBySkill.values.fold<int>(0, (a, b) => a + b);
    final ok = _okBySkill.values.fold<int>(0, (a, b) => a + b);
    final overall = tot == 0 ? 0 : (100 * ok / tot).round();
    final cefr = app.engine.rank < 6 ? ['A1', 'A2', 'B1', 'B2', 'C1', 'C1+', 'C2'][app.engine.rank] : 'C2';

    final labels = {
      'v': tr('Kosakata & Hukum', 'Vocab & Grammar', 'Léxico y Gramática', 'Lexique & Grammaire', 'Wortschatz & Grammatik', 'Léxico e Gramática'),
      'l': tr('Balai Dengar', 'Listening', 'Audición', 'Écoute', 'Hören', 'Escuta'),
      'r': tr('Balai Baca', 'Reading', 'Lectura', 'Lecture', 'Lesen', 'Leitura'),
      'w': tr('Balai Tulis', 'Writing', 'Escritura', 'Écrit', 'Schreiben', 'Escrita'),
      's': tr('Panggung Tutur', 'Speaking', 'Oral', 'Oral', 'Sprechen', 'Oral'),
    };

    String? weakestKey;
    double weakestRatio = 1.0;
    for (final k in const ['v', 'l', 'r', 'w', 's']) {
      final t = _totBySkill[k] ?? 0;
      if (t <= 0) continue;
      final r = (_okBySkill[k] ?? 0) / t;
      if (r < weakestRatio) {
        weakestRatio = r;
        weakestKey = k;
      }
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: Space.md),
          const Center(child: WaxSealStamp(size: 56)),
          const SizedBox(height: Space.sm),
          Text(bp.name, textAlign: TextAlign.center, style: T.display(25, pal.ink)),
          const SizedBox(height: Space.xs),
          Text(
            '$overall% · ${tr('Kesiapan setara CEFR', 'CEFR-aligned readiness', 'Nivel orientativo MCER', 'Préparation CECR', 'GER-Vorbereitung', 'Prontidão QCER')} $cefr',
            textAlign: TextAlign.center,
            style: T.numeric(17, pal.goldInk, w: FontWeight.w700),
          ),
          const SizedBox(height: Space.md),
          FolioCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final k in ['v', 'l', 'r', 'w', 's'])
                  if ((_totBySkill[k] ?? 0) > 0) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(labels[k]!, style: T.body(14.5, pal.ink, w: FontWeight.w600)),
                        Text('${_okBySkill[k]}/${_totBySkill[k]}', style: T.numeric(14, pal.muted)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Bar((_okBySkill[k] ?? 0) / max(1, _totBySkill[k] ?? 1)),
                    const SizedBox(height: Space.sm),
                  ],
              ],
            ),
          ),
          if (weakestKey != null) ...[
            const SizedBox(height: Space.sm),
            VellumBanner(
              tint: look.accent,
              child: Text(
                tr(
                  'Saran latihan lanjutan: perkuat ${labels[weakestKey]!} di Balai Serikat (${(weakestRatio * 100).round()}%).',
                  'Recommended next focus: reinforce ${labels[weakestKey]!} in the Guild (${(weakestRatio * 100).round()}%).',
                  'Enfoque sugerido: refuerza ${labels[weakestKey]!} en el Gremio (${(weakestRatio * 100).round()}%).',
                  'Conseil de suite : renforce ${labels[weakestKey]!} dans la Guilde (${(weakestRatio * 100).round()}%).',
                  'Empfohlener Fokus: ${labels[weakestKey]!} in der Gilde vertiefen (${(weakestRatio * 100).round()}%).',
                  'Foco recomendado: reforce ${labels[weakestKey]!} na Guilda (${(weakestRatio * 100).round()}%).',
                ),
                style: T.body(14, pal.ink, w: FontWeight.w600),
              ),
            ),
          ],
          const SizedBox(height: Space.sm),
          VellumBanner(tint: pal.muted, child: Text(bp.disclaimer, style: T.body(13.5, pal.muted))),
          const SizedBox(height: Space.md),
          InkButton(tr('Kembali ke Balai Ujian', 'Done', 'Volver', 'Terminer', 'Fertig', 'Concluir'), onTap: () => setState(() => _active = null)),
        ],
      ),
    );
  }
}
