/// ArenaGuildSection (embedded inside Arena) + shared GuildWingCover header.
/// Automatically synchronizes with the active kingdom mode (`App.I.realm`, `banner`, `rank`, `voice`, `letters`, `clash/via`).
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
import 'law.dart';
import 'motion.dart';
import 'pixel.dart' show garbTint;
import 'run.dart';
import 'surfaces.dart';
import 'theme.dart';
import 'widgets.dart';

String guildExamLabel(App app) => switch (app.realm) {
  'en' => app.banner == 'ielts' ? 'IELTS Academic' : 'TOEFL iBT',
  'de' => 'Goethe-Zertifikat',
  'es' => 'DELE & SIELE',
  'fr' => 'DELF & DALF',
  _ => 'Celpe-Bras & CAPLE',
};

String guildName() =>
    tr('Balai Serikat', 'Training Guild', 'Gremio', 'Guilde', 'Gilde', 'Guilda');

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

class GuildCoverStat {
  final String icon;
  final String value;
  final String label;
  const GuildCoverStat(this.icon, this.value, this.label);
}

/// Shared illustrated StoryCover + evergreen/gilt 3-tile summary bar + JewelRule
/// used by the 4 Guild wing unit-list screens and the Exam Hall lobby.
class GuildWingCover extends StatelessWidget {
  final String scene;
  final String art;
  final String title;
  final String subtitle;
  final List<GuildCoverStat> stats;
  final VoidCallback onBack;

  const GuildWingCover({
    super.key,
    required this.scene,
    required this.art,
    required this.title,
    required this.subtitle,
    required this.stats,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final app = App.I;
    return StoryCover(
      day: scene,
      night: scene,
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
                  onTap: onBack,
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
                      Label(guildName(), color: Gilt.light),
                      Text(
                        title,
                        style: T.display(28, Gilt.paper, height: 1.08),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          KingdomArms(app.realm, height: 20),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              subtitle,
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
                Art(art, size: 74),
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
                for (var i = 0; i < stats.length; i++) ...[
                  if (i > 0)
                    const SizedBox(width: 1, height: 28, child: ColoredBox(color: Color(0x668db0a1))),
                  _GuildSummaryTile(stats[i].icon, stats[i].value, stats[i].label),
                ],
              ],
            ),
          ),
        ],
      ),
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
/// compact status/priority row, optional monolingual `via` banner, 2x2 painted skill wings,
/// Exam Hall, Hall of Laws, and Training Ground.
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
                          child: Text(
                            name,
                            style: T.body(15, app.via == code ? pal.onAccent : pal.ink, w: FontWeight.w600),
                          ),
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

  String _progressText(WingStat? stat) {
    if (stat == null || stat.total == 0) return '—';
    final word = tr('kukuh', 'solid', 'firmes', 'ancrés', 'gefestigt', 'firmes');
    return '${stat.solid}/${stat.total} $word';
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
        final examLabel = guildExamLabel(app);
        final nemeses = app.game.nemeses.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChapterLabel(guildName()),
            const SizedBox(height: 10),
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
              const SizedBox(height: 10),
            ],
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
                      onTap: () => _launchGuildPriority(context, app, lawDueList, guildEngine, guildBook, _refresh),
                      label: guildName(),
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
                    art: 'guild-speak',
                    title: tr('Panggung Tutur', 'Speaking', 'Expresión oral', 'Oral', 'Sprechen', 'Fala'),
                    progress: _progressText(spkStat),
                    due: spkStat?.due ?? 0,
                    onTap: () => Navigator.of(context)
                        .push(paperRoute(context, GuildSpeakPage(book: guildBook)))
                        .then((_) => _refresh()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SkillTile(
                    art: 'guild-listen',
                    title: tr('Balai Dengar', 'Listening', 'Escucha', 'Écoute', 'Hören', 'Escuta'),
                    progress: _progressText(lisStat),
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
                    art: 'guild-read',
                    title: tr('Balai Baca', 'Reading', 'Lectura', 'Lecture', 'Lesen', 'Leitura'),
                    progress: _progressText(readStat),
                    due: readStat?.due ?? 0,
                    onTap: () => Navigator.of(context)
                        .push(pageTurnRoute(context, GuildReadPage(book: guildBook)))
                        .then((_) => _refresh()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SkillTile(
                    art: 'guild-write',
                    title: tr('Balai Tulis', 'Writing', 'Escritura', 'Écriture', 'Schreiben', 'Escrita'),
                    progress: _progressText(wrtStat),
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
                  const SizedBox(width: 8),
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
                  const SizedBox(width: 8),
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
  final String art;
  final String title;
  final String progress;
  final int due;
  final VoidCallback onTap;

  const _SkillTile({
    required this.art,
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
      goldRim: due > 0,
      padding: const EdgeInsets.all(Space.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 114),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Art(art, size: 48),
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
            const SizedBox(height: Space.xs),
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
