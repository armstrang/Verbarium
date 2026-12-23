/// GuildHub (Tab 1): Quiet Royal Codex training guild across 5 target languages x 6 instructional languages.
/// Automatically synchronizes with the active kingdom mode (`App.I.realm`, `banner`, `rank`, `voice`, `letters`, `clash/via`).
/// Organized around 1 primary action + 3 compact sub-tabs (Latihan 2x2 · Hukum · Ujian) with zero duplicate switchers.
library;

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/lang.dart';
import '../data/guild.dart';
import '../data/law.dart';
import '../engine/guild_engine.dart';
import '../engine/law_engine.dart';
import 'art.dart';
import 'crest.dart';
import 'guild_exam.dart';
import 'guild_listen.dart';
import 'guild_read.dart';
import 'guild_speak.dart';
import 'guild_write.dart';
import 'icons.dart';
import 'law.dart';
import 'motion.dart';
import 'pixel.dart' show garbTint;
import 'run.dart';
import 'surfaces.dart';
import 'theme.dart';
import 'widgets.dart';

String _guildExamLabel(App app) => switch (app.realm) {
  'en' => app.banner == 'ielts' ? 'IELTS Academic' : 'TOEFL iBT',
  'de' => 'Goethe-Zertifikat',
  'es' => 'DELE & SIELE',
  'fr' => 'DELF & DALF',
  _ => 'Celpe-Bras & CAPLE',
};

String _guildName() =>
    tr('Balai Serikat', 'Training Guild', 'Gremio', 'Guilde', 'Gilde', 'Guilda');

/// Opens the full Training Guild hub for the kingdom being played.
Future<void> openGuildHub(BuildContext context) =>
    Navigator.of(context).push(pageTurnRoute<void>(context, const GuildHub()));

class GuildDue {
  static final ValueNotifier<int> count = ValueNotifier<int>(0);

  static Future<void> refresh() async {
    try {
      final app = App.I;
      final lawBook = await LawBook.load(app.realm);
      final guildBook = await GuildLoader.load(app.realm);
      final lawDue = LawEngine(app.store, lawBook, clock: app.engine.now).due().length;
      final gDue = GuildEngine(app.store, guildBook, clock: app.engine.now)
          .dueTotal(app.engine.rank, banner: app.banner, lawDue: lawDue);
      count.value = gDue;
    } catch (_) {
      // ignore if manifest unavailable in unit harnesses
    }
  }
}

/// Entry card into the Training Guild on Today and inside KingdomScreen, modelled after LawCard.
class GuildCard extends StatefulWidget {
  const GuildCard({super.key});

  @override
  State<GuildCard> createState() => _GuildCardState();
}

class _GuildCardState extends State<GuildCard> {
  String _modeKey = '';
  Future<(GuildBook, LawBook)>? _books;

  void _ensureLoaded(App app) {
    final nextKey = '${app.realm}:${app.banner}:${app.langCode}:${app.via}';
    if (nextKey == _modeKey && _books != null) return;
    _modeKey = nextKey;
    final realm = app.realm;
    _books = Future.wait([GuildLoader.load(realm), LawBook.load(realm)])
        .then((res) => (res[0] as GuildBook, res[1] as LawBook));
  }

  @override
  Widget build(BuildContext context) {
    final app = App.I;
    final look = Look.of(context);
    final pal = look.pal;
    _ensureLoaded(app);
    return FutureBuilder<(GuildBook, LawBook)>(
      future: _books,
      builder: (context, snap) {
        final pair = snap.data;
        final examLabel = _guildExamLabel(app);
        var due = 0;
        if (pair != null) {
          final (gb, lb) = pair;
          final lawDue = LawEngine(app.store, lb, clock: app.engine.now).due().length;
          due = GuildEngine(app.store, gb, clock: app.engine.now)
              .dueTotal(app.engine.rank, banner: app.banner, lawDue: lawDue);
        }
        final line = due > 0
            ? tr(
                '$examLabel · $due latihan menunggu',
                '$examLabel · $due items waiting',
                '$examLabel · $due ejercicios pendientes',
                '$examLabel · $due exercices à revoir',
                '$examLabel · $due Übungen fällig',
                '$examLabel · $due exercícios pendentes',
              )
            : '$examLabel · ${tr(
                'Tutur · Dengar · Baca · Tulis · Ujian',
                'Speak · Listen · Read · Write · Exam',
                'Hablar · Escuchar · Leer · Escribir · Examen',
                'Oral · Écoute · Lecture · Écriture · Examen',
                'Sprechen · Hören · Lesen · Schreiben · Prüfung',
                'Fala · Escuta · Leitura · Escrita · Exame',
              )}';
        return Press(
          label: '${_guildName()}. $line',
          onTap: () => openGuildHub(context).then((_) => GuildDue.refresh()),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            decoration: BoxDecoration(
              color: pal.field,
              border: Border.all(color: due > 0 ? look.accent : pal.line, width: due > 0 ? 1.6 : 1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Art('books', size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_guildName(), style: T.display(21, pal.ink)),
                      Text(line, style: T.body(14.5, pal.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (due > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: look.accent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('$due', style: T.numeric(13, pal.onAccent, w: FontWeight.w700)),
                  )
                else
                  Icon(Icons.chevron_right, color: pal.muted),
              ],
            ),
          ),
        );
      },
    );
  }
}

void _launchGuildPriority(
  BuildContext context,
  App app,
  List<Decree> lawDueList,
  GuildEngine? guildEngine,
  GuildBook? guildBook,
  VoidCallback onDone,
) {
  if (lawDueList.isNotEmpty) {
    openLawHall(context).then((_) {
      GuildDue.refresh();
      onDone();
    });
    return;
  }
  final next = guildEngine?.nextPriority(app.engine.rank, banner: app.banner);
  if (next == null) {
    Navigator.of(context).push(paperRoute(context, GuildSpeakPage(book: guildBook))).then((_) {
      GuildDue.refresh();
      onDone();
    });
    return;
  }
  switch (next.$1) {
    case GuildWing.speak:
      Navigator.of(context)
          .push(paperRoute(context, GuildSpeakPage(book: guildBook, initialUnitId: next.$2)))
          .then((_) {
            GuildDue.refresh();
            onDone();
          });
    case GuildWing.listen:
      Navigator.of(context)
          .push(paperRoute(context, GuildListenPage(book: guildBook, initialUnitId: next.$2)))
          .then((_) {
            GuildDue.refresh();
            onDone();
          });
    case GuildWing.read:
      Navigator.of(context)
          .push(pageTurnRoute(context, GuildReadPage(book: guildBook, initialUnitId: next.$2)))
          .then((_) {
            GuildDue.refresh();
            onDone();
          });
    case GuildWing.write:
      Navigator.of(context)
          .push(paperRoute(context, GuildWritePage(book: guildBook, initialUnitId: next.$2)))
          .then((_) {
            GuildDue.refresh();
            onDone();
          });
    default:
      openLawHall(context).then((_) {
        GuildDue.refresh();
        onDone();
      });
  }
}

/// Guild section embedded directly inside Arena below FightCard:
/// compact status/priority row, 2x2 skill wings, Exam Hall, Hall of Laws, and Training Ground.
class ArenaGuildSection extends StatefulWidget {
  const ArenaGuildSection({super.key});

  @override
  State<ArenaGuildSection> createState() => _ArenaGuildSectionState();
}

class _ArenaGuildSectionState extends State<ArenaGuildSection> {
  String _modeKey = '';
  LawBook? _law;
  GuildBook? _guild;

  void _syncMode(App app) {
    final nextKey = '${app.realm}:${app.banner}:${app.langCode}:${app.via}';
    if (nextKey == _modeKey && _law != null && _guild != null) return;
    _modeKey = nextKey;
    _loadBooks(app, nextKey);
  }

  Future<void> _loadBooks(App app, String key) async {
    final lb = await LawBook.load(app.realm);
    final gb = await GuildLoader.load(app.realm);
    if (!mounted || key != _modeKey) return;
    final lawDue = LawEngine(app.store, lb, clock: app.engine.now).due().length;
    GuildDue.count.value =
        GuildEngine(app.store, gb, clock: app.engine.now).dueTotal(app.engine.rank, banner: app.banner, lawDue: lawDue);
    setState(() {
      _law = lb;
      _guild = gb;
    });
  }

  void _refresh() {
    GuildDue.refresh();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) {
        final app = App.I;
        final look = Look.of(context);
        final pal = look.pal;
        _syncMode(app);

        final lawBook = _law;
        final guildBook = _guild;
        final lawEngine = lawBook == null ? null : LawEngine(app.store, lawBook, clock: app.engine.now);
        final guildEngine = guildBook == null ? null : GuildEngine(app.store, guildBook, clock: app.engine.now);
        final lawDueList = lawEngine?.due() ?? const <Decree>[];
        final spkStat = guildEngine?.wingStat(GuildWing.speak, app.engine.rank, banner: app.banner);
        final lisStat = guildEngine?.wingStat(GuildWing.listen, app.engine.rank, banner: app.banner);
        final readStat = guildEngine?.wingStat(GuildWing.read, app.engine.rank, banner: app.banner);
        final wrtStat = guildEngine?.wingStat(GuildWing.write, app.engine.rank, banner: app.banner);
        final totalDue =
            guildEngine?.dueTotal(app.engine.rank, banner: app.banner, lawDue: lawDueList.length) ?? lawDueList.length;
        final examLabel = _guildExamLabel(app);
        final nemeses = app.game.nemeses.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChapterLabel(_guildName()),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              decoration: BoxDecoration(
                color: pal.field,
                border: Border.all(color: totalDue > 0 ? pal.gold : pal.line, width: totalDue > 0 ? 1.4 : 1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Press(
                      onTap: () => openGuildHub(context).then((_) => _refresh()),
                      label: _guildName(),
                      child: Row(
                        children: [
                          const Art('books', size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  totalDue > 0
                                      ? tr(
                                          '$totalDue latihan siap diulang',
                                          '$totalDue items due for review',
                                          '$totalDue ejercicios pendientes',
                                          '$totalDue exercices à revoir',
                                          '$totalDue Übungen fällig',
                                          '$totalDue exercícios pendentes',
                                        )
                                      : '${app.kingdom.name} · $examLabel',
                                  style: T.body(15, pal.ink, w: FontWeight.w700),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  totalDue > 0
                                      ? '${app.kingdom.name} · $examLabel'
                                      : tr(
                                          'Empat sayap keterampilan siap dilatih',
                                          'Four skill wings ready to train',
                                          'Cuatro salas listas para entrenar',
                                          'Quatre ailes prêtes à s’entraîner',
                                          'Vier Übungsflügel stehen bereit',
                                          'Quatro alas prontas para treinar',
                                        ),
                                  style: T.body(13, pal.muted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Press(
                    onTap: () => _launchGuildPriority(context, app, lawDueList, guildEngine, guildBook, _refresh),
                    label: tr('Mulai', 'Start', 'Empezar', 'Démarrer', 'Starten', 'Iniciar'),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48, minWidth: 74),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: look.accent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        tr('Mulai →', 'Start →', 'Ir →', 'Go →', 'Los →', 'Ir →'),
                        style: T.body(13.5, pal.onAccent, w: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SkillTile(
                    icon: Glyph.speaking,
                    title: tr('Panggung Tutur', 'Speaking', 'Expresión oral', 'Oral', 'Sprechen', 'Fala'),
                    progress: spkStat != null && spkStat.total > 0 ? '${spkStat.solid}/${spkStat.total}' : '—',
                    due: spkStat?.due ?? 0,
                    onTap: () => Navigator.of(context)
                        .push(paperRoute(context, GuildSpeakPage(book: guildBook)))
                        .then((_) => _refresh()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SkillTile(
                    icon: Glyph.horn,
                    title: tr('Balai Dengar', 'Listening', 'Escucha', 'Écoute', 'Hören', 'Escuta'),
                    progress: lisStat != null && lisStat.total > 0 ? '${lisStat.solid}/${lisStat.total}' : '—',
                    due: lisStat?.due ?? 0,
                    onTap: () => Navigator.of(context)
                        .push(paperRoute(context, GuildListenPage(book: guildBook)))
                        .then((_) => _refresh()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _SkillTile(
                    icon: Glyph.tome,
                    title: tr('Balai Baca', 'Reading', 'Lectura', 'Lecture', 'Lesen', 'Leitura'),
                    progress: readStat != null && readStat.total > 0 ? '${readStat.solid}/${readStat.total}' : '—',
                    due: readStat?.due ?? 0,
                    onTap: () => Navigator.of(context)
                        .push(pageTurnRoute(context, GuildReadPage(book: guildBook)))
                        .then((_) => _refresh()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SkillTile(
                    icon: Glyph.quill,
                    title: tr('Balai Tulis', 'Writing', 'Escritura', 'Écriture', 'Schreiben', 'Escrita'),
                    progress: wrtStat != null && wrtStat.total > 0 ? '${wrtStat.solid}/${wrtStat.total}' : '—',
                    due: wrtStat?.due ?? 0,
                    onTap: () => Navigator.of(context)
                        .push(paperRoute(context, GuildWritePage(book: guildBook)))
                        .then((_) => _refresh()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ChapterLabel(
              tr(
                'Ujian & latihan',
                'Exams & drills',
                'Exámenes y práctica',
                'Examens et exercices',
                'Prüfungen & Übung',
                'Exames e treinos',
              ),
            ),
            const SizedBox(height: 10),
            FolioCard(
              onTap: () => Navigator.of(context)
                  .push(paperRoute(context, GuildExamPage(book: guildBook, lawBook: lawBook)))
                  .then((_) => _refresh()),
              label: tr('Balai Ujian', 'Exam Hall', 'Sala de examen', 'Salle d’examen', 'Prüfungssaal', 'Sala de Exame'),
              padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
              child: Row(
                children: [
                  const Art('journal', size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Balai Ujian', 'Exam Hall', 'Sala de examen', 'Salle d’examen', 'Prüfungssaal', 'Sala de Exame'),
                          style: T.display(20, pal.ink),
                        ),
                        Text(
                          '$examLabel · ${tr('10m cepat · 25m penuh', '10m quick · 25m full', '10m rápido · 25m completo', '10 min rapide · 25 min complet', '10 Min. kurz · 25 Min. voll', '10m rápido · 25m completo')}',
                          style: T.body(14, pal.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: pal.muted),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const LawCard(),
            const SizedBox(height: 10),
            FolioCard(
              onTap: () => Navigator.of(context)
                  .push(runRoute(const RunScreen(kind: RunKind.learn, practice: true)))
                  .then((_) => _refresh()),
              label: tr(
                'Lapangan Latihan & Buronan',
                'Training Ground & Bounties',
                'Campo de práctica',
                'Terrain d’exercice',
                'Übungsfeld',
                'Campo de Treino',
              ),
              padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
              child: Row(
                children: [
                  const Art('swords', size: 34),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(
                            'Lapangan Latihan & Buronan',
                            'Training Ground & Bounties',
                            'Campo de práctica',
                            'Terrain d’exercice',
                            'Übungsfeld',
                            'Campo de Treino',
                          ),
                          style: T.body(15, pal.ink, w: FontWeight.w700),
                        ),
                        Text(
                          nemeses > 0
                              ? tr(
                                  '$nemeses kata buronan siap diulang bebas',
                                  '$nemeses bounty words ready for free practice',
                                  '$nemeses palabras difíciles listas',
                                  '$nemeses mots fragiles prêts',
                                  '$nemeses schwierige Wörter bereit',
                                  '$nemeses palavras difíceis prontas',
                                )
                              : tr(
                                  'Ulangi kata lemah tanpa mengubah jadwal FSRS',
                                  'Drill weak words without altering your FSRS schedule',
                                  'Repasa palabras débiles sin alterar tu calendario',
                                  'Entraîne les mots fragiles sans toucher au FSRS',
                                  'Schwache Wörter frei üben ohne FSRS-Änderung',
                                  'Treine palavras difíceis sem mudar o FSRS',
                                ),
                          style: T.body(13, pal.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: pal.muted),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class GuildHub extends StatefulWidget {
  final VoidCallback? onGoToRealm;
  const GuildHub({super.key, this.onGoToRealm});

  @override
  State<GuildHub> createState() => _GuildHubState();
}

class _GuildHubState extends State<GuildHub> {
  String _modeKey = '';
  LawBook? _law;
  GuildBook? _guild;
  int _subtab = 0; // 0: Latihan, 1: Hukum, 2: Ujian

  void _syncMode(App app) {
    final nextKey = '${app.realm}:${app.banner}:${app.langCode}:${app.via}';
    if (nextKey == _modeKey && _law != null && _guild != null) return;
    _modeKey = nextKey;
    _loadBooks(app, nextKey);
  }

  Future<void> _loadBooks(App app, String key) async {
    final lb = await LawBook.load(app.realm);
    final gb = await GuildLoader.load(app.realm);
    if (!mounted || key != _modeKey) return;
    final lawDue = LawEngine(app.store, lb, clock: app.engine.now).due().length;
    GuildDue.count.value =
        GuildEngine(app.store, gb, clock: app.engine.now).dueTotal(app.engine.rank, banner: app.banner, lawDue: lawDue);
    setState(() {
      _law = lb;
      _guild = gb;
    });
  }

  void _pickVia(BuildContext context, App app) {
    final pal = Look.of(context).pal;
    const opts = [
      ('en', 'English'),
      ('id', 'Indonesia'),
      ('es', 'Español'),
      ('fr', 'Français'),
      ('de', 'Deutsch'),
      ('pt', 'Português'),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: pal.elevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Rad.frame)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr(
                  'Bahasa Arti & Glosa',
                  'Meaning & Gloss Language',
                  'Idioma de glosas',
                  'Langue des gloses',
                  'Bedeutungssprache',
                  'Idioma dos sentidos',
                ),
                style: T.display(22, pal.ink),
              ),
              const SizedBox(height: Space.sm),
              Wrap(
                spacing: Space.xs,
                runSpacing: Space.xs,
                children: [
                  for (final (code, name) in opts)
                    if (code != app.realm)
                      Press(
                        onTap: () {
                          app.chooseVia(code);
                          Navigator.of(ctx).pop();
                        },
                        label: name,
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.symmetric(horizontal: Space.md),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: app.via == code ? Look.of(context).accent : pal.field,
                            borderRadius: BorderRadius.circular(Rad.folio),
                            border: Border.all(color: pal.borderStrong),
                          ),
                          child: Text(name, style: T.body(15, app.via == code ? pal.onAccent : pal.ink, w: FontWeight.w600)),
                        ),
                      ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _launchPriority(
    BuildContext context,
    App app,
    List<Decree> lawDueList,
    GuildEngine? guildEngine,
    GuildBook? guildBook,
  ) {
    if (lawDueList.isNotEmpty) {
      openLawHall(context).then((_) => GuildDue.refresh());
      return;
    }
    final next = guildEngine?.nextPriority(app.engine.rank, banner: app.banner);
    if (next == null) {
      Navigator.of(context)
          .push(paperRoute(context, GuildSpeakPage(book: guildBook)))
          .then((_) => GuildDue.refresh());
      return;
    }
    switch (next.$1) {
      case GuildWing.speak:
        Navigator.of(context)
            .push(paperRoute(context, GuildSpeakPage(book: guildBook, initialUnitId: next.$2)))
            .then((_) => GuildDue.refresh());
      case GuildWing.listen:
        Navigator.of(context)
            .push(paperRoute(context, GuildListenPage(book: guildBook, initialUnitId: next.$2)))
            .then((_) => GuildDue.refresh());
      case GuildWing.read:
        Navigator.of(context)
            .push(pageTurnRoute(context, GuildReadPage(book: guildBook, initialUnitId: next.$2)))
            .then((_) => GuildDue.refresh());
      case GuildWing.write:
        Navigator.of(context)
            .push(paperRoute(context, GuildWritePage(book: guildBook, initialUnitId: next.$2)))
            .then((_) => GuildDue.refresh());
      default:
        openLawHall(context).then((_) => GuildDue.refresh());
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) {
        final app = App.I;
        final look = Look.of(context);
        final pal = look.pal;
        _syncMode(app);

        final lawBook = _law;
        final guildBook = _guild;
        final lawEngine = lawBook == null ? null : LawEngine(app.store, lawBook, clock: app.engine.now);
        final guildEngine = guildBook == null ? null : GuildEngine(app.store, guildBook, clock: app.engine.now);
        final lawDueList = lawEngine?.due() ?? const <Decree>[];
        final spkStat = guildEngine?.wingStat(GuildWing.speak, app.engine.rank, banner: app.banner);
        final lisStat = guildEngine?.wingStat(GuildWing.listen, app.engine.rank, banner: app.banner);
        final readStat = guildEngine?.wingStat(GuildWing.read, app.engine.rank, banner: app.banner);
        final wrtStat = guildEngine?.wingStat(GuildWing.write, app.engine.rank, banner: app.banner);
        final totalDue =
            guildEngine?.dueTotal(app.engine.rank, banner: app.banner, lawDue: lawDueList.length) ?? lawDueList.length;
        final lawSealed = lawEngine == null || lawBook == null
            ? 0
            : [for (var t = 0; t <= app.engine.rank; t++) lawEngine.sealedIn(t, app.engine.rank)].fold(0, (a, b) => a + b);
        final lawTotal = lawBook == null
            ? 0
            : [for (var t = 0; t <= app.engine.rank; t++) lawBook.tier(t).length].fold(0, (a, b) => a + b);

        final examLabel = _guildExamLabel(app);
        final solidTotal =
            (spkStat?.solid ?? 0) + (lisStat?.solid ?? 0) + (readStat?.solid ?? 0) + (wrtStat?.solid ?? 0);

        final subtabView = switch (_subtab) {
          1 => _buildLawSubtab(context, app, look, lawBook, lawEngine, lawDueList, lawSealed, lawTotal),
          2 => _buildExamSubtab(context, app, look, guildBook, lawBook, examLabel),
          _ => _buildSkillsSubtab(context, look, guildBook, spkStat, lisStat, readStat, wrtStat),
        };

        return Leaf(
          padding: EdgeInsets.zero,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              StoryCover(
                day: 'study',
                night: 'study',
                jewel: garbTint(app.game.job.garb),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(8, 8, 16, 14),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xef0a2320), Color(0xd0071913), Color(0x550a2320)],
                          stops: [0, .62, 1],
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Press(
                            onTap: () => Navigator.of(context).maybePop(),
                            label: tr('Kembali', 'Back', 'Volver', 'Retour', 'Zurück', 'Voltar'),
                            child: const SizedBox.square(
                              dimension: 48,
                              child: Icon(Icons.arrow_back, color: Gilt.paper),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Label(_guildName(), color: Gilt.light),
                                Text(
                                  tr('Guild', 'Guild', 'Gremio', 'Guilde', 'Gilde', 'Guilda'),
                                  style: T.display(30, Gilt.paper, height: 1.08),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    KingdomArms(app.realm, height: 20),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '${app.kingdom.name} · ${app.kingdom.language} · ${rankNames[app.engine.rank]} · $examLabel',
                                        style: T.body(13, Gilt.light, w: FontWeight.w500),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Art('books', size: 74),
                        ],
                      ),
                    ),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(colors: [Gilt.pine, Gilt.evergreen, Gilt.pine]),
                        border: Border(top: BorderSide(color: Gilt.rule)),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                      child: Row(
                        children: [
                          _GuildSummaryTile(
                            'books',
                            '$totalDue',
                            tr('menunggu', 'due', 'pendientes', 'à revoir', 'fällig', 'pendentes'),
                          ),
                          const SizedBox(width: 1, height: 28, child: ColoredBox(color: Color(0x668db0a1))),
                          _GuildSummaryTile(
                            'aegis',
                            '$solidTotal',
                            tr('kukuh', 'solid', 'firmes', 'ancrés', 'gefestigt', 'firmes'),
                          ),
                          const SizedBox(width: 1, height: 28, child: ColoredBox(color: Color(0x668db0a1))),
                          _GuildSummaryTile(
                            'crown',
                            '$lawSealed/$lawTotal',
                            tr('hukum', 'laws', 'leyes', 'lois', 'Gesetze', 'leis'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(17, 18, 17, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (app.clash) ...[
                      VellumBanner(
                        tint: pal.gold,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                tr(
                                  'Mode monolingual aktif · Glosa memakai bahasa: ${app.via.toUpperCase()}',
                                  'Monolingual mode active · Gloss language: ${app.via.toUpperCase()}',
                                  'Modo monolingüe activo · Glosas vía: ${app.via.toUpperCase()}',
                                  'Mode monolingue actif · Gloses via : ${app.via.toUpperCase()}',
                                  'Einsprachiger Modus · Erklärungen über: ${app.via.toUpperCase()}',
                                  'Modo monolíngue ativo · Sentidos via: ${app.via.toUpperCase()}',
                                ),
                                style: T.body(13.5, pal.ink),
                              ),
                            ),
                            const SizedBox(width: Space.xs),
                            Press(
                              onTap: () => _pickVia(context, app),
                              label: tr('Ubah', 'Change', 'Cambiar', 'Changer', 'Ändern', 'Mudar'),
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Text(
                                  tr('Ubah', 'Change', 'Cambiar', 'Changer', 'Ändern', 'Mudar'),
                                  style: T.body(13.5, pal.goldInk, w: FontWeight.w700),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Space.md),
                    ],

                    // 1 Primary Action Card at Top
                    Rise(
                      delay: Dur.step,
                      child: FolioCard(
                        strong: true,
                        accentEdge: look.accent,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    tr(
                                      'ANTREAN FSRS-6',
                                      'FSRS-6 QUEUE',
                                      'COLA FSRS-6',
                                      'FILE FSRS-6',
                                      'FSRS-6-PLAN',
                                      'FILA FSRS-6',
                                    ),
                                    style: T.smallCaps(12, pal.goldInk),
                                  ),
                                ),
                                if (totalDue > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: look.accent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text('$totalDue', style: T.numeric(12.5, pal.onAccent, w: FontWeight.w700)),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              totalDue > 0
                                  ? tr(
                                      '$totalDue latihan siap diulang di ${app.kingdom.name}',
                                      '$totalDue Guild items ready for review',
                                      '$totalDue ejercicios listos para repasar',
                                      '$totalDue exercices prêts à réviser',
                                      '$totalDue Einheiten zur Wiederholung fällig',
                                      '$totalDue exercícios prontos para revisar',
                                    )
                                  : tr(
                                      'Semua ulangan tuntas. Pilih balai di bawah.',
                                      'All due reviews complete. Pick a wing below.',
                                      'Repasos al día. Elige una sala abajo.',
                                      'Toutes les révisions sont faites. Choisis une aile.',
                                      'Alle Wiederholungen erledigt. Wähle einen Flügel.',
                                      'Todas as revisões em dia. Escolha uma ala.',
                                    ),
                              style: T.body(15.5, pal.ink, w: FontWeight.w700),
                            ),
                            const SizedBox(height: Space.sm),
                            InkButton(
                              tr(
                                'Mulai Latihan Berikutnya →',
                                'Start Next Practice →',
                                'Iniciar siguiente práctica →',
                                'Commencer la suite →',
                                'Nächste Übung starten →',
                                'Iniciar próximo treino →',
                              ),
                              onTap: () => _launchPriority(context, app, lawDueList, guildEngine, guildBook),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: Space.md),

                    // 3 Compact Sub-Tabs with Magnetic Sliding Pill
                    CodexSegmentedBar<int>(
                      items: [
                        (0, tr('Latihan', 'Practice', 'Práctica', 'Pratique', 'Übung', 'Treino')),
                        (1, tr('Hukum', 'Laws', 'Leyes', 'Lois', 'Gesetze', 'Leis')),
                        (2, tr('Ujian', 'Exam', 'Examen', 'Examen', 'Prüfung', 'Exame')),
                      ],
                      value: _subtab,
                      onChanged: (next) => setState(() {
                        _subtab = next;
                      }),
                    ),

                    const SizedBox(height: Space.md),

                    AnimatedSwitcher(
                      duration: Dur.of(Dur.enter, look.calm),
                      child: KeyedSubtree(key: ValueKey(_subtab), child: subtabView),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSkillsSubtab(
    BuildContext context,
    Look look,
    GuildBook? guildBook,
    WingStat? spkStat,
    WingStat? lisStat,
    WingStat? readStat,
    WingStat? wrtStat,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _SkillTile(
                icon: Glyph.speaking,
                title: tr('Panggung Tutur', 'Speaking', 'Expresión oral', 'Oral', 'Sprechen', 'Fala'),
                progress: spkStat != null && spkStat.total > 0 ? '${spkStat.solid}/${spkStat.total}' : '—',
                due: spkStat?.due ?? 0,
                onTap: () => Navigator.of(context)
                    .push(paperRoute(context, GuildSpeakPage(book: guildBook)))
                    .then((_) => GuildDue.refresh()),
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: _SkillTile(
                icon: Glyph.horn,
                title: tr('Balai Dengar', 'Listening', 'Escucha', 'Écoute', 'Hören', 'Escuta'),
                progress: lisStat != null && lisStat.total > 0 ? '${lisStat.solid}/${lisStat.total}' : '—',
                due: lisStat?.due ?? 0,
                onTap: () => Navigator.of(context)
                    .push(paperRoute(context, GuildListenPage(book: guildBook)))
                    .then((_) => GuildDue.refresh()),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.sm),
        Row(
          children: [
            Expanded(
              child: _SkillTile(
                icon: Glyph.tome,
                title: tr('Balai Baca', 'Reading', 'Lectura', 'Lecture', 'Lesen', 'Leitura'),
                progress: readStat != null && readStat.total > 0 ? '${readStat.solid}/${readStat.total}' : '—',
                due: readStat?.due ?? 0,
                onTap: () => Navigator.of(context)
                    .push(pageTurnRoute(context, GuildReadPage(book: guildBook)))
                    .then((_) => GuildDue.refresh()),
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: _SkillTile(
                icon: Glyph.quill,
                title: tr('Balai Tulis', 'Writing', 'Escritura', 'Écriture', 'Schreiben', 'Escrita'),
                progress: wrtStat != null && wrtStat.total > 0 ? '${wrtStat.solid}/${wrtStat.total}' : '—',
                due: wrtStat?.due ?? 0,
                onTap: () => Navigator.of(context)
                    .push(paperRoute(context, GuildWritePage(book: guildBook)))
                    .then((_) => GuildDue.refresh()),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLawSubtab(
    BuildContext context,
    App app,
    Look look,
    LawBook? lawBook,
    LawEngine? lawEngine,
    List<Decree> lawDueList,
    int lawSealed,
    int lawTotal,
  ) {
    final pal = look.pal;
    final rank = app.engine.rank;
    final decrees = lawBook?.tier(rank) ?? const <Decree>[];
    final nextDecree = lawEngine?.next(rank);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FolioCard(
          goldRim: lawSealed > 0 && lawSealed == lawTotal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${tr('Hukum', 'Laws of', 'Leyes de', 'Lois de', 'Gesetze', 'Leis de')} ${rankNames[rank]}',
                          style: T.display(22, pal.ink),
                        ),
                        Text(
                          tr(
                            '$lawSealed dari $lawTotal bersegel emas',
                            '$lawSealed of $lawTotal sealed in gold',
                            '$lawSealed de $lawTotal selladas',
                            '$lawSealed sur $lawTotal scellées',
                            '$lawSealed von $lawTotal besiegelt',
                            '$lawSealed de $lawTotal seladas',
                          ),
                          style: T.body(13.5, pal.muted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: pal.bg,
                      borderRadius: BorderRadius.circular(Rad.folio),
                      border: Border.all(color: pal.gold),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const DecreeSeal(LawState.sealed),
                        const SizedBox(width: 6),
                        Text('$lawSealed', style: T.numeric(13.5, pal.ink, w: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.sm),
              InkButton(
                lawDueList.isNotEmpty
                    ? tr(
                        'Ulang ${lawDueList.length} hukum →',
                        'Review ${lawDueList.length} laws →',
                        'Repasar ${lawDueList.length} leyes →',
                        'Réviser ${lawDueList.length} lois →',
                        '${lawDueList.length} Gesetze wiederholen →',
                        'Revisar ${lawDueList.length} leis →',
                      )
                    : (nextDecree != null
                          ? '${tr('Pelajari', 'Learn', 'Aprender', 'Apprendre', 'Lernen', 'Aprender')}: ${nextDecree.name}'
                          : tr('Buka Balai Hukum →', 'Open Hall of Laws →', 'Abrir Sala de Leyes →', 'Ouvrir Salle des Lois →', 'Halle der Gesetze öffnen →', 'Abrir Salão das Leis →')),
                onTap: () => openLawHall(context).then((_) => GuildDue.refresh()),
              ),
              if (decrees.isNotEmpty && lawEngine != null) ...[
                const SizedBox(height: Space.sm),
                for (final d in decrees.take(2))
                  Padding(
                    padding: const EdgeInsets.only(top: Space.xs),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.xs),
                      decoration: BoxDecoration(
                        color: pal.bg,
                        borderRadius: BorderRadius.circular(Rad.folio),
                        border: Border.all(color: pal.line),
                      ),
                      child: Row(
                        children: [
                          DecreeSeal(lawEngine.state(d, rank)),
                          const SizedBox(width: Space.xs),
                          Expanded(
                            child: Text(
                              d.name,
                              style: T.body(14, pal.ink, w: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: Space.xs),
        GhostButton(
          tr(
            'Buka Balai Hukum lengkap ›',
            'Open full Hall of Laws ›',
            'Abrir Sala de Leyes completa ›',
            'Ouvrir la Salle des Lois ›',
            'Alle Gesetze ansehen ›',
            'Abrir Salão das Leis completo ›',
          ),
          onTap: () => openLawHall(context).then((_) => GuildDue.refresh()),
        ),
      ],
    );
  }

  Widget _buildExamSubtab(
    BuildContext context,
    App app,
    Look look,
    GuildBook? guildBook,
    LawBook? lawBook,
    String examLabel,
  ) {
    final pal = look.pal;
    final nemeses = app.game.nemeses.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FolioCard(
          accentEdge: Color(app.kingdom.tint),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr(
                  'TARGET RESMI KERAJAAN',
                  'OFFICIAL KINGDOM TARGET',
                  'OBJETIVO DEL REINO',
                  'OBJECTIF DU ROYAUME',
                  'REICHSPRÜFUNG',
                  'META DO REINO',
                ),
                style: T.smallCaps(12, pal.goldInk),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Art('journal', size: 30),
                  const SizedBox(width: 8),
                  Expanded(child: Text(examLabel, style: T.display(22, pal.ink))),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                tr(
                  'Uji Cepat 10 menit atau Simulasi Penuh 25 menit sesuai kerajaan aktif.',
                  '10-minute Quick Check or 25-minute Full Simulation matched to your active kingdom.',
                  'Prueba rápida 10m o simulacro completo 25m del reino activo.',
                  'Test rapide 10 min ou simulation complète 25 min du royaume actif.',
                  '10-Min-Kurzcheck oder 25-Min-Gesamtsimulation für das aktive Reich.',
                  'Teste rápido 10m ou simulado completo 25m do reino ativo.',
                ),
                style: T.body(14, pal.muted),
              ),
              const SizedBox(height: Space.sm),
              InkButton(
                tr(
                  'Buka Balai Ujian ($examLabel) →',
                  'Open Exam Hall ($examLabel) →',
                  'Abrir Sala de examen ($examLabel) →',
                  'Ouvrir Salle d’examen ($examLabel) →',
                  'Prüfungssaal öffnen ($examLabel) →',
                  'Abrir Sala de Exame ($examLabel) →',
                ),
                onTap: () => Navigator.of(context)
                    .push(paperRoute(context, GuildExamPage(book: guildBook, lawBook: lawBook)))
                    .then((_) => GuildDue.refresh()),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.sm),
        // Single canonical home for Training Ground & Bounties
        FolioCard(
          onTap: () => Navigator.of(context)
              .push(runRoute(const RunScreen(kind: RunKind.learn, practice: true)))
              .then((_) => GuildDue.refresh()),
          label: tr(
            'Lapangan Latihan & Buronan',
            'Training Ground & Bounties',
            'Campo de práctica',
            'Terrain d’exercice',
            'Übungsfeld',
            'Campo de Treino',
          ),
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
          child: Row(
            children: [
              const Art('swords', size: 28),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(
                        'Lapangan Latihan & Buronan',
                        'Training Ground & Bounties',
                        'Campo de práctica',
                        'Terrain d’exercice',
                        'Übungsfeld',
                        'Campo de Treino',
                      ),
                      style: T.body(15, pal.ink, w: FontWeight.w700),
                    ),
                    Text(
                      nemeses > 0
                          ? tr(
                              '$nemeses kata buronan siap diulang bebas',
                              '$nemeses bounty words ready for free practice',
                              '$nemeses palabras difíciles listas',
                              '$nemeses mots fragiles prêts',
                              '$nemeses schwierige Wörter bereit',
                              '$nemeses palavras difíceis prontas',
                            )
                          : tr(
                              'Ulangi kata lemah tanpa mengubah jadwal FSRS',
                              'Drill weak words without altering your FSRS schedule',
                              'Repasa palabras débiles sin alterar tu calendario',
                              'Entraîne les mots fragiles sans toucher au FSRS',
                              'Schwache Wörter frei üben ohne FSRS-Änderung',
                              'Treine palavras difíceis sem mudar o FSRS',
                            ),
                      style: T.body(13, pal.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right, size: 20, color: pal.muted),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuildSummaryTile extends StatelessWidget {
  final String icon;
  final String value;
  final String label;
  const _GuildSummaryTile(this.icon, this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        label: '$value $label',
        child: ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (MediaQuery.textScalerOf(context).scale(14) < 17) ...[
                Art(icon, size: 22),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(value, style: T.display(20, Gilt.paper, height: 1.05)),
                    ),
                    Text(
                      label,
                      style: T.body(11.5, Gilt.light, height: 1.15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkillTile extends StatelessWidget {
  final Glyph icon;
  final String title;
  final String progress;
  final int due;
  final VoidCallback onTap;

  const _SkillTile({
    required this.icon,
    required this.title,
    required this.progress,
    required this.due,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    return FolioCard(
      onTap: onTap,
      label: title,
      padding: const EdgeInsets.all(Space.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 108),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: pal.bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: pal.line),
                  ),
                  child: Center(child: CodexIcon(icon, size: 20, color: due > 0 ? look.accent : pal.ink)),
                ),
                if (due > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: look.accent.withValues(alpha: pal.dark ? 0.18 : 0.10),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: look.accent),
                    ),
                    child: Text('$due', style: T.numeric(12.5, look.accent, w: FontWeight.w700)),
                  ),
              ],
            ),
            const SizedBox(height: Space.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: T.body(15.5, pal.ink, w: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(progress, style: T.numeric(12.5, pal.muted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
