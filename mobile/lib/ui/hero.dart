/// Karakter: the hero and everything that belongs to them — the job and the path that led to it, the build that
/// decides the next one, level, the four figures, gear, the week's quests, feats and the honorary title worn.
library;

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/lang.dart';
import '../engine/engine.dart';
import '../engine/game.dart';
import '../engine/jobs.dart';
import 'codex.dart';
import 'pixel.dart';
import 'root.dart';
import 'lore.dart';
import 'run.dart' show runRoute, stageName;
import 'motion.dart';
import 'art.dart';
import 'avatar_picker.dart';
import 'theme.dart';
import 'widgets.dart';

class HeroTab extends StatelessWidget {
  const HeroTab({super.key});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final e = App.I.engine, g = App.I.game;
    final rank = e.rank;
    final job = g.job;
    final earned = g.earned;
    final titled = Game.feats.where((f) => f.title != null && earned.contains(f.id)).toList();
    final perks = [for (final j in g.path.skip(1)) j];
    final dye = garbTint(job.garb);
    final short = MediaQuery.sizeOf(context).height < 700;
    // Leave a separate lane on either side for gear and the story button.
    final size = (MediaQuery.sizeOf(context).width - 146).clamp(148.0, short ? 188.0 : 215.0);
    return TabBody(
      cover: StoryCover(
        day: 'court',
        night: 'hall',
        jewel: dye,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(17, 6, 14, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Label(
                      tr('Karakter', 'Character', 'Personaje', 'Personnage', 'Figur', 'Personagem'),
                      color: Gilt.paper,
                    ),
                  ),
                  const Flexible(
                    flex: 2,
                    child: Align(alignment: Alignment.centerRight, child: ChangeAvatar()),
                  ),
                ],
              ),
            ),
            Press(
              onTap: () => Navigator.of(context).push(runRoute(LorePage(job: job, rank: rank))),
              label: tr(
                'Kisah ${job.name}',
                'Story of the ${job.name}',
                'Historia de ${job.name}',
                'Histoire de ${job.name}',
                'Geschichte des ${job.name}',
                'História de ${job.name}',
              ),
              child: SizedBox(
                width: double.infinity,
                height: size * 1.125 + 20,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Positioned(bottom: 12, child: SunDial(size * 1.13)),
                    Positioned(
                      bottom: 6,
                      child: Container(
                        width: size * .72,
                        height: 18,
                        decoration: const BoxDecoration(
                          color: Color(0x55071915),
                          borderRadius: BorderRadius.all(Radius.elliptical(80, 9)),
                          boxShadow: [BoxShadow(color: Color(0x44071915), blurRadius: 7)],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Rise(
                        child: HeroSprite(
                          jobId: job.id,
                          garb: job.garb,
                          tier: job.tier,
                          weapon: g.tone('weapon'),
                          shield: g.tone('shield'),
                          cloak: g.tone('cloak'),
                          livery: App.I.livery,
                          pose: e.dueCount == 0 && e.plan().fresh == 0 ? HeroPose.read : HeroPose.idle,
                          size: size,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      top: 0,
                      bottom: 8,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final slot in const ['weapon', 'shield', 'cloak'])
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: _Slot(slot, preview: true),
                            ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 14,
                      bottom: 18,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 54, maxWidth: 80),
                        padding: const EdgeInsets.fromLTRB(7, 5, 7, 6),
                        decoration: BoxDecoration(
                          color: Gilt.pine,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Gilt.rule),
                        ),
                        child: Column(
                          children: [
                            const Art('journal', size: 34),
                            Text(
                              tr('Kisah', 'Story', 'Historia', 'Récit', 'Story', 'História'),
                              textAlign: TextAlign.center,
                              style: T.body(13, Gilt.light, w: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 9, 14, 16),
              decoration: BoxDecoration(
                border: const Border(top: BorderSide(color: Gilt.rule)),
                gradient: LinearGradient(colors: [Gilt.pine, Color.lerp(Gilt.pine, dye, .28)!, Gilt.pine]),
              ),
              child: Column(
                children: [
                  Text(job.name, textAlign: TextAlign.center, style: T.display(34, Gilt.paper)),
                  Text(
                    '${rankNames[rank]}${rank < Engine.maxRank ? ' ${stageName(e.stage)}' : ''} · Level ${g.level}',
                    textAlign: TextAlign.center,
                    style: T.body(16, Gilt.light, w: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      children: [
        const SizedBox(height: 20),
        if (g.title.isNotEmpty) Text(g.title, textAlign: TextAlign.center, style: T.display(21, pal.ink)),
        if (g.level >= 5) LevelOrnament(g.level),
        Text(job.hint, textAlign: TextAlign.center, style: T.display(17, pal.muted, italic: true)),
        const SizedBox(height: 12),
        Bar(g.levelShare, height: 7),
        const SizedBox(height: 5),
        Text(
          tr(
            '${g.toNext} XP lagi ke level ${g.level + 1}',
            '${g.toNext} XP to level ${g.level + 1}',
            '${g.toNext} XP para el nivel ${g.level + 1}',
            '${g.toNext} XP avant le niveau ${g.level + 1}',
            '${g.toNext} XP bis Stufe ${g.level + 1}',
            '${g.toNext} XP até o nível ${g.level + 1}',
          ),
          textAlign: TextAlign.center,
          style: T.body(14, pal.muted),
        ),
        const SizedBox(height: 18),
        ChapterLabel(
          tr(
            'Jalan job',
            'The path of jobs',
            'El camino de oficios',
            'La voie des métiers',
            'Der Weg der Berufe',
            'O caminho das profissões',
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final (i, j) in g.path.indexed) ...[
              if (i > 0) Text('›', style: T.body(16, pal.muted)),
              Press(
                onTap: () => Navigator.of(context).push(paperRoute<void>(context, LorePage(job: j, rank: i))),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.fromLTRB(4, 3, 11, 3),
                  decoration: BoxDecoration(
                    color: j == job ? look.accent : pal.field,
                    border: Border.all(color: j == job ? pal.gold : pal.line),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipOval(
                        child: ColoredBox(color: Gilt.evergreen, child: Portrait(j.id, size: 38)),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(j.name, style: T.body(14.5, j == job ? pal.onAccent : pal.ink, w: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (rank < Engine.maxRank) ...[
              Text('›', style: T.body(16, pal.muted)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  border: Border.all(color: pal.muted),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text('?', style: T.body(14.5, pal.muted)),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: pal.field,
            border: Border.all(color: pal.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  'Perk yang terkumpul',
                  'Perks gathered',
                  'Ventajas reunidas',
                  'Atouts réunis',
                  'Gesammelte Vorteile',
                  'Vantagens reunidas',
                ),
                style: T.body(13.5, pal.muted),
              ),
              const SizedBox(height: 4),
              if (perks.isEmpty)
                Text(
                  tr(
                    'Job pertamamu ditentukan saat kamu dinobatkan menjadi Squire. Bukan kamu yang memilih: cara belajarmu yang menentukan.',
                    'Your first job is decided when you are crowned Squire. You do not choose it: the way you learn does.',
                    'Tu primer oficio se decide cuando te coronan Squire. No lo eliges tú: lo decide tu manera de aprender.',
                    'Ton premier métier se décide quand tu es couronné Squire. Tu ne le choisis pas : ta façon d’apprendre le fait.',
                    'Dein erster Beruf wird entschieden, wenn du zum Squire gekrönt wirst. Du wählst ihn nicht: Deine Art zu lernen tut es.',
                    'Sua primeira profissão é decidida quando você é coroado Squire. Você não a escolhe: seu jeito de aprender escolhe.',
                  ),
                  style: T.body(15, pal.ink, height: 1.45),
                )
              else
                for (final j in perks)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text('${j.name}: ${j.perk.text}', style: T.body(15, pal.ink, height: 1.4)),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const _BuildBlock(),
        const SizedBox(height: 10),
        InkButton(
          tr(
            'Kitab kata',
            'Book of words',
            'Libro de palabras',
            'Livre des mots',
            'Buch der Wörter',
            'Livro das palavras',
          ),
          outline: true,
          onTap: () => Navigator.of(context).push(pageTurnRoute<void>(context, const CodexPage())),
        ),
        const SizedBox(height: 22),
        ChapterLabel(tr('Kemampuan', 'Figures', 'Cifras', 'Chiffres', 'Kennzahlen', 'Números')),
        const SizedBox(height: 6),
        _Figure(
          tr('Ingatan', 'Memory', 'Memoria', 'Mémoire', 'Gedächtnis', 'Memória'),
          g.memory,
          tr(
            'kata kukuh dari ranah yang sudah kamu masuki',
            'solid words out of the lands you have entered',
            'palabras firmes de las tierras que ya pisaste',
            'mots ancrés des terres où tu es entré',
            'gefestigte Wörter aus den Ländern, die du betreten hast',
            'palavras firmes das terras em que você entrou',
          ),
        ),
        _Figure(
          tr('Ketepatan', 'Accuracy', 'Precisión', 'Précision', 'Genauigkeit', 'Precisão'),
          g.accuracy,
          tr(
            'jawaban benar dari 100 terakhir',
            'right answers out of the last 100',
            'respuestas correctas de las últimas 100',
            'bonnes réponses sur les 100 dernières',
            'richtige Antworten von den letzten 100',
            'respostas certas entre as últimas 100',
          ),
        ),
        _Figure(
          tr('Kecepatan', 'Speed', 'Rapidez', 'Rapidité', 'Tempo', 'Rapidez'),
          g.speed,
          tr(
            'dari waktu rata-rata mengisi celah',
            'from the average time to fill a gap',
            'según el tiempo medio para completar un hueco',
            'd’après le temps moyen pour remplir un trou',
            'aus der durchschnittlichen Zeit pro Lücke',
            'pelo tempo médio para preencher uma lacuna',
          ),
        ),
        _Figure(
          tr('Ketekunan', 'Diligence', 'Constancia', 'Assiduité', 'Fleiß', 'Constância'),
          g.diligence,
          tr(
            '${g.activeDays14} dari 14 hari terakhir kamu belajar',
            'you studied on ${g.activeDays14} of the last 14 days',
            'estudiaste ${g.activeDays14} de los últimos 14 días',
            'tu as étudié ${g.activeDays14} des 14 derniers jours',
            'du hast an ${g.activeDays14} der letzten 14 Tage gelernt',
            'você estudou em ${g.activeDays14} dos últimos 14 dias',
          ),
        ),
        const SizedBox(height: 22),
        ChapterLabel(tr('Perlengkapan', 'Gear', 'Equipo', 'Équipement', 'Ausrüstung', 'Equipamento')),
        const SizedBox(height: 6),
        for (final slot in const ['weapon', 'shield', 'cloak']) _Slot(slot),
        const SizedBox(height: 22),
        Label(
          tr(
            'Quest minggu ini',
            'This week\'s quests',
            'Misiones de la semana',
            'Quêtes de la semaine',
            'Aufgaben dieser Woche',
            'Missões da semana',
          ),
        ),
        const SizedBox(height: 4),
        for (final q in g.weekly) QuestRow(q),
        const SizedBox(height: 22),
        if (titled.isNotEmpty) ...[
          Label(
            tr(
              'Gelar kehormatan',
              'Honorary title',
              'Título honorífico',
              'Titre honorifique',
              'Ehrentitel',
              'Título honorário',
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in <Feat?>[null, ...titled])
                Press(
                  onTap: () {
                    g.setTitle(f?.id ?? '');
                    App.I.changed();
                  },
                  child: Semantics(
                    selected: g.titleFeat?.id == f?.id,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: g.titleFeat?.id == f?.id ? pal.ink : Colors.transparent,
                        border: Border.all(color: pal.ink, width: 1.5),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        f == null
                            ? tr('Tanpa gelar', 'No title', 'Sin título', 'Aucun titre', 'Kein Titel', 'Sem título')
                            : f.title!,
                        style: T.body(15.5, g.titleFeat?.id == f?.id ? pal.bg : pal.ink, w: FontWeight.w500),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
        ],
        Label(
          tr(
            'Pencapaian · ${earned.length} dari ${Game.feats.length}',
            'Feats · ${earned.length} of ${Game.feats.length}',
            'Hazañas · ${earned.length} de ${Game.feats.length}',
            'Exploits · ${earned.length} sur ${Game.feats.length}',
            'Taten · ${earned.length} von ${Game.feats.length}',
            'Feitos · ${earned.length} de ${Game.feats.length}',
          ),
        ),
        const SizedBox(height: 4),
        for (final f in Game.feats)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: pal.line)),
            ),
            child: Row(
              children: [
                Icon(
                  earned.contains(f.id) ? Icons.check_circle_outline : Icons.circle_outlined,
                  size: 22,
                  color: earned.contains(f.id) ? pal.good : pal.muted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        f.name,
                        style: T.body(16.5, earned.contains(f.id) ? pal.ink : pal.muted, w: FontWeight.w500),
                      ),
                      Text(
                        '${f.text}${f.title == null ? '' : tr(' · gelar "${f.title}"', ' · title "${f.title}"', ' · título «${f.title}»', ' · titre « ${f.title} »', ' · Titel „${f.title}“', ' · título “${f.title}”')}',
                        style: T.body(14.5, pal.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The build of the title being won, the branches it can lead to, and the way to the map of all jobs. A branch not
/// yet reached is a shadow without a name.
/// the week's focus in words: what the app trains now, and why
String focusText(String f) => switch (f) {
  'p' => tr(
    'Minggu ini: ketelitian. Kata yang bentuknya berubah dan kata panjang selalu datang sebagai celah.',
    'This week: precision. Words that change their form and long words always come as gaps.',
    'Esta semana: precisión. Las palabras que cambian de forma y las largas siempre vienen como huecos.',
    'Cette semaine : la précision. Les mots qui changent de forme et les mots longs viennent toujours en trous.',
    'Diese Woche: Genauigkeit. Wörter, die ihre Form ändern, und lange Wörter kommen immer als Lücke.',
    'Esta semana: precisão. Palavras que mudam de forma e palavras longas sempre vêm como lacunas.',
  ),
  's' => tr(
    'Minggu ini: kecepatan. Melawan penjaga tahap, jawaban yang cepat untuk panjang katanya memukul dua kali.',
    'This week: swiftness. Against a guard of the road, an answer quick for the length of its word strikes twice.',
    'Esta semana: rapidez. Contra un guardián del camino, una respuesta rápida para el largo de su palabra golpea dos veces.',
    'Cette semaine : la rapidité. Contre un gardien de la route, une réponse vive pour la longueur du mot frappe deux fois.',
    'Diese Woche: Schnelligkeit. Gegen einen Wächter des Weges trifft eine für die Wortlänge schnelle Antwort zweimal.',
    'Esta semana: rapidez. Contra um guardião do caminho, uma resposta rápida para o tamanho da palavra golpeia duas vezes.',
  ),
  'i' => tr(
    'Minggu ini: ingatan lama. Kata yang pernah kamu lupa didahulukan di antara kata yang sulit.',
    'This week: insight. Words you forgot before come first among the hard ones.',
    'Esta semana: perspicacia. Las palabras que ya olvidaste vienen primero entre las difíciles.',
    'Cette semaine : la perspicacité. Les mots déjà oubliés passent en premier parmi les difficiles.',
    'Diese Woche: Einsicht. Schon einmal vergessene Wörter kommen unter den schweren zuerst.',
    'Esta semana: perspicácia. Palavras que você já esqueceu vêm primeiro entre as difíceis.',
  ),
  'e' => tr(
    'Minggu ini: ketekunan. Sesi dibuat pendek supaya mudah datang setiap hari.',
    'This week: endurance. Sittings are kept short so that coming every day is easy.',
    'Esta semana: constancia. Las sesiones son cortas para que venir cada día sea fácil.',
    'Cette semaine : l’endurance. Les séances restent courtes pour qu’il soit facile de venir chaque jour.',
    'Diese Woche: Ausdauer. Die Runden bleiben kurz, damit du leicht jeden Tag kommst.',
    'Esta semana: constância. As sessões ficam curtas para ser fácil vir todo dia.',
  ),
  _ => tr(
    'Belum ada fokus. Setelah beberapa hari, app memilih satu sisi untuk dilatih tiap minggu.',
    'No focus yet. After a few days the app picks one side to train each week.',
    'Aún no hay enfoque. Tras unos días, la app elige un lado para entrenar cada semana.',
    'Pas encore d’objectif. Après quelques jours, l’app choisit un côté à travailler chaque semaine.',
    'Noch kein Schwerpunkt. Nach ein paar Tagen wählt die App jede Woche eine Seite zum Üben.',
    'Ainda sem foco. Depois de alguns dias, o app escolhe um lado para treinar a cada semana.',
  ),
};

/// a family of words by name: a kind of word, words that change their form, or an ending
String familyName(String f) {
  if (f.startsWith('pos:')) return posName(f.substring(4));
  if (f == 'form') {
    return tr(
      'bentuk kata (lampau, jamak, -ing)',
      'word forms (past, plural, -ing)',
      'formas de palabra (pasado, plural, -ing)',
      'formes du mot (passé, pluriel, -ing)',
      'Wortformen (Vergangenheit, Plural, -ing)',
      'formas da palavra (passado, plural, -ing)',
    );
  }
  return tr(
    'kata berakhiran $f',
    'words ending in $f',
    'palabras en $f',
    'mots en $f',
    'Wörter auf $f',
    'palavras em $f',
  );
}

/// Watak belajar: what the answers show about this learner, and what the app does about it this week
class TraitBlock extends StatelessWidget {
  const TraitBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final g = App.I.game;
    final fam = g.weakFamily;
    final weak = g.weakness();
    final honesty = g.honesty;
    final len = g.sittingLength;
    Widget line(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(t, style: T.body(15, pal.ink, height: 1.45)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Label(
          tr(
            'Watak belajar',
            'How you learn',
            'Cómo aprendes',
            'Ta façon d’apprendre',
            'Wie du lernst',
            'Como você aprende',
          ),
        ),
        const SizedBox(height: 8),
        line(focusText(g.focus)),
        if (weak != null) line(weak),
        if (fam != null)
          line(
            tr(
              'Yang paling sering meleset: ${familyName(fam)}.',
              'What slips most often: ${familyName(fam)}.',
              'Lo que más falla: ${familyName(fam)}.',
              'Ce qui échappe le plus : ${familyName(fam)}.',
              'Was am häufigsten danebengeht: ${familyName(fam)}.',
              'O que mais escapa: ${familyName(fam)}.',
            ),
          ),
        if (honesty != null)
          line(
            honesty >= 50
                ? tr(
                    'Kamu jujur saat tidak tahu. Itu membuat jadwal ulanganmu tepat.',
                    'You say so when you don’t know. That keeps your reviews well timed.',
                    'Dices cuando no sabes. Así tus repasos llegan a tiempo.',
                    'Tu le dis quand tu ne sais pas. Tes révisions tombent ainsi au bon moment.',
                    'Du sagst es, wenn du es nicht weißt. So kommen deine Wiederholungen zur rechten Zeit.',
                    'Você diz quando não sabe. Assim suas revisões chegam na hora certa.',
                  )
                : tr(
                    'Kamu sering menebak. Tekan "Belum tahu" saja: jadwal ulanganmu jadi lebih tepat.',
                    'You often guess. Just press "I don’t know": your reviews will be better timed.',
                    'Sueles adivinar. Pulsa "No lo sé": tus repasos llegarán más a tiempo.',
                    'Tu devines souvent. Appuie sur « Je ne sais pas » : tes révisions tomberont plus juste.',
                    'Du rätst oft. Drück einfach „Weiß ich nicht“: deine Wiederholungen kommen dann besser getaktet.',
                    'Você costuma chutar. Toque em "Não sei": suas revisões ficam mais bem marcadas.',
                  ),
          ),
        if (len != null)
          line(
            tr(
              'Sesimu biasanya $len kartu.',
              'Your sittings usually run $len cards.',
              'Tus sesiones suelen tener $len tarjetas.',
              'Tes séances comptent d’habitude $len cartes.',
              'Deine Runden haben meist $len Karten.',
              'Suas sessões costumam ter $len cartas.',
            ),
          ),
      ],
    );
  }
}

class _BuildBlock extends StatelessWidget {
  const _BuildBlock();

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final g = App.I.game;
    final b = g.build;
    final next = g.nextJobs;
    final heading = g.heading;
    final known = g.known;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Label(
          tr(
            'Arah build',
            'Where your build leans',
            'Hacia dónde se inclina tu estilo',
            'Vers où penche ton style',
            'Wohin dein Build neigt',
            'Para onde seu build pende',
          ),
        ),
        const SizedBox(height: 6),
        if (b.total == 0)
          Text(
            tr(
              'Belum cukup jawaban untuk dibaca. Empat sisi di bawah diukur dari mutu jawabanmu, bukan banyaknya.',
              'Not enough answers to read yet. The four sides below are measured by how well you answer, not how much.',
              'Aún no hay respuestas suficientes. Los cuatro lados de abajo miden lo bien que respondes, no cuánto.',
              'Pas encore assez de réponses. Les quatre côtés ci-dessous mesurent la qualité de tes réponses, pas leur nombre.',
              'Noch zu wenige Antworten. Die vier Seiten unten messen, wie gut du antwortest, nicht wie viel.',
              'Ainda não há respostas suficientes. Os quatro lados abaixo medem quão bem você responde, não quanto.',
            ),
            style: T.body(15, pal.muted, height: 1.45),
          ),
        for (var i = 0; i < 4; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Semantics(
              label: '${statNames[i]} ${b.v[i]}',
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    SizedBox(
                      width: 96,
                      child: Text(statNames[i], style: T.body(15.5, pal.ink, w: FontWeight.w500)),
                    ),
                    Expanded(child: Bar(b.v[i] / 100, height: 6)),
                    SizedBox(
                      width: 46,
                      child: Text(
                        b.total == 0 ? '–' : '${b.v[i]}',
                        textAlign: TextAlign.right,
                        style: T.body(15, pal.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 4),
        Text(
          tr(
            'Precision: kata yang kamu tahu ditulis persis, dalam bentuk yang tepat. Swiftness: cepat untuk panjang katanya. Insight: masih ingat kata yang sempat pudar. Endurance: datang di banyak hari dan kabut tetap tipis. Banyaknya jawaban tidak menambah apa pun.',
            'Precision: words you know, written exactly and in the right form. Swiftness: quick for the length of the word. Insight: remembering words that had begun to fade. Endurance: showing up on many days and keeping the fog thin. How many answers you give adds nothing.',
            'Precision: las palabras que conoces, escritas con exactitud y en la forma correcta. Swiftness: rapidez según el largo de la palabra. Insight: recordar palabras que empezaban a borrarse. Endurance: venir muchos días y mantener la niebla fina. Responder más no suma nada.',
            'Precision : les mots que tu connais, écrits exactement et sous la bonne forme. Swiftness : rapide pour la longueur du mot. Insight : te souvenir de mots qui commençaient à s’effacer. Endurance : venir de nombreux jours et garder le brouillard léger. Répondre plus n’ajoute rien.',
            'Precision: Wörter, die du kennst, genau und in der richtigen Form geschrieben. Swiftness: schnell für die Länge des Wortes. Insight: Wörter noch wissen, die schon verblassten. Endurance: an vielen Tagen da sein und den Nebel dünn halten. Mehr Antworten zählen nicht mehr.',
            'Precision: palavras que você conhece, escritas com exatidão e na forma certa. Swiftness: rapidez para o tamanho da palavra. Insight: lembrar palavras que já começavam a sumir. Endurance: aparecer em muitos dias e manter a névoa fina. Responder mais não soma nada.',
          ),
          style: T.body(14.5, pal.muted, height: 1.45),
        ),
        const SizedBox(height: 18),
        // opened once there is something to read: fifty answers
        if (App.I.game.answers >= 50)
          const TraitBlock()
        else
          Text(
            tr(
              'Watak belajarmu terbaca setelah 50 jawaban.',
              'How you learn can be read after 50 answers.',
              'Cómo aprendes se podrá leer tras 50 respuestas.',
              'Ta façon d’apprendre se lira après 50 réponses.',
              'Wie du lernst, lässt sich nach 50 Antworten ablesen.',
              'Como você aprende poderá ser lido depois de 50 respostas.',
            ),
            style: T.body(14.5, pal.muted, height: 1.45),
          ),
        if (next.isNotEmpty) ...[
          const SizedBox(height: 18),
          Label(
            tr(
              'Jalan berikutnya',
              'The paths ahead',
              'Los caminos por delante',
              'Les voies à venir',
              'Die Wege vor dir',
              'Os caminhos à frente',
            ),
          ),
          const SizedBox(height: 8),
          for (final j in next) _PathRow(j, known: known.contains(j.id), pointed: heading?.id == j.id),
          const SizedBox(height: 4),
          Text(
            tr(
              'Job ditentukan saat penobatan, dari build-mu waktu itu. Tidak bisa dipilih dan tidak bisa diganti.',
              'The job is decided at the coronation, from your build at that moment. It cannot be chosen and cannot be changed.',
              'El oficio se decide en la coronación, según tu estilo en ese momento. No se puede elegir ni cambiar.',
              'Le métier se décide au couronnement, d’après ton style à ce moment-là. Il ne peut être ni choisi ni changé.',
              'Der Beruf wird bei der Krönung entschieden, nach deinem Build in diesem Moment. Er lässt sich weder wählen noch ändern.',
              'A profissão é decidida na coroação, pelo seu build naquele momento. Não pode ser escolhida nem trocada.',
            ),
            style: T.body(14.5, pal.muted, height: 1.45),
          ),
        ],
        const SizedBox(height: 10),
        InkButton(
          tr(
            'Peta job',
            'Map of jobs',
            'Mapa de oficios',
            'Carte des métiers',
            'Karte der Berufe',
            'Mapa das profissões',
          ),
          outline: true,
          onTap: () => Navigator.of(context).push(paperRoute<void>(context, const JobMapPage())),
        ),
      ],
    );
  }
}

class _PathRow extends StatelessWidget {
  final Job job;
  final bool known, pointed;
  const _PathRow(this.job, {required this.known, required this.pointed});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: pointed ? pal.field : Colors.transparent,
        border: Border.all(color: pointed ? pal.ink : pal.line, width: 1.5),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        children: [
          known
              ? Portrait(job.id, size: 44)
              : HeroSprite(jobId: job.id, garb: job.garb, tier: job.tier, shadow: true, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(known ? job.name : '? ? ?', style: T.display(21, known ? pal.ink : pal.muted)),
                Text(job.hint, style: T.body(15, pal.muted, height: 1.35)),
                if (pointed)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      tr(
                        'Build-mu kini mengarah ke sini',
                        'Your build points here now',
                        'Tu estilo apunta aquí ahora',
                        'Ton style mène ici en ce moment',
                        'Hierhin zeigt dein Build jetzt',
                        'Seu build aponta para cá agora',
                      ),
                      style: T.body(14.5, pal.ink, w: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Every job on one page, title by title. What has been held is drawn in colour with its name and perk; the rest
/// are shadows. The hidden ones only give a riddle.
class JobMapPage extends StatelessWidget {
  const JobMapPage({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final g = App.I.game;
    final known = g.known;
    final mine = {for (final j in g.path) j.id};
    final seenAll = Jobs.all.where((j) => known.contains(j.id)).length;
    return Leaf(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Press(
                onTap: () => Navigator.of(context).pop(),
                label: tr('Kembali', 'Back', 'Volver', 'Retour', 'Zurück', 'Voltar'),
                child: SizedBox(width: 48, height: 48, child: Icon(Icons.arrow_back, color: pal.ink)),
              ),
              Expanded(
                child: Text(
                  tr(
                    'Peta job',
                    'Map of jobs',
                    'Mapa de oficios',
                    'Carte des métiers',
                    'Karte der Berufe',
                    'Mapa das profissões',
                  ),
                  style: T.display(25, pal.ink),
                ),
              ),
              Text('$seenAll / ${Jobs.all.length}', style: T.body(15.5, pal.muted)),
              const SizedBox(width: 8),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 24),
              children: [
                Text(
                  tr(
                    '${Jobs.visible.length} job terlihat di peta, ${Jobs.secret.length} lagi tersembunyi. Yang pernah kamu pegang tampil berwarna; sisanya bayangan sampai kamu sendiri tiba di sana.',
                    '${Jobs.visible.length} jobs are on the map, ${Jobs.secret.length} more are hidden. Those you have held are in colour; the rest stay shadows until you get there yourself.',
                    'Hay ${Jobs.visible.length} oficios en el mapa y ${Jobs.secret.length} más ocultos. Los que has tenido aparecen en color; el resto son sombras hasta que llegues allí.',
                    '${Jobs.visible.length} métiers sont sur la carte, ${Jobs.secret.length} autres sont cachés. Ceux que tu as tenus sont en couleur ; les autres restent des ombres jusqu’à ce que tu y arrives.',
                    '${Jobs.visible.length} Berufe stehen auf der Karte, ${Jobs.secret.length} weitere sind verborgen. Was du schon hattest, ist farbig; der Rest bleibt Schatten, bis du selbst dort ankommst.',
                    '${Jobs.visible.length} profissões estão no mapa, outras ${Jobs.secret.length} estão ocultas. As que você já teve aparecem em cor; o resto fica na sombra até você chegar lá.',
                  ),
                  style: T.body(15.5, pal.muted, height: 1.45),
                ),
                for (var t = 0; t <= Engine.maxRank; t++) ...[
                  const SizedBox(height: 18),
                  Label(rankNames[t]),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 12,
                    children: [
                      for (final j in Jobs.tier(t)) _JobTile(j, known: known.contains(j.id), mine: mine.contains(j.id)),
                    ],
                  ),
                ],
                const SizedBox(height: 22),
                Label(tr('Tersembunyi', 'Hidden', 'Oculto', 'Caché', 'Verborgen', 'Oculta')),
                const SizedBox(height: 6),
                for (final j in Jobs.secret)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: pal.line)),
                    ),
                    child: Row(
                      children: [
                        known.contains(j.id)
                            ? Portrait(j.id, size: 40)
                            : HeroSprite(jobId: j.id, garb: j.garb, tier: j.tier, shadow: true, size: 36),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                known.contains(j.id) ? j.name : '? ? ?',
                                style: T.display(20, known.contains(j.id) ? pal.ink : pal.muted),
                              ),
                              Text(
                                known.contains(j.id) ? j.perk.text : j.hint,
                                style: T.body(15, pal.muted, height: 1.35),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JobTile extends StatelessWidget {
  final Job job;
  final bool known, mine;
  const _JobTile(this.job, {required this.known, required this.mine});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    return Semantics(
      label: known
          ? '${job.name}. ${job.perk.text}'
          : tr(
              'Job yang belum dikenal',
              'A job not yet known',
              'Un oficio aún desconocido',
              'Un métier encore inconnu',
              'Ein noch unbekannter Beruf',
              'Uma profissão ainda desconhecida',
            ),
      child: ExcludeSemantics(
        child: Container(
          width: 106,
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          decoration: BoxDecoration(
            color: mine ? pal.field : Colors.transparent,
            border: Border.all(color: mine ? pal.ink : pal.line, width: 1.5),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Column(
            children: [
              known
                  ? Portrait(job.id, size: 48)
                  : HeroSprite(jobId: job.id, garb: job.garb, tier: job.tier, shadow: true, size: 44),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  known ? job.name : '? ? ?',
                  style: T.body(14.5, known ? pal.ink : pal.muted, w: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  final String name, note;
  final int value;
  const _Figure(this.name, this.value, this.note);

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Semantics(
        label: tr(
          '$name $value dari 100. $note',
          '$name $value out of 100. $note',
          '$name $value de 100. $note',
          '$name $value sur 100. $note',
          '$name $value von 100. $note',
          '$name $value de 100. $note',
        ),
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(name, style: T.body(16.5, pal.ink, w: FontWeight.w500)),
                  ),
                  Text('$value', style: T.display(22, pal.ink, height: 1)),
                ],
              ),
              const SizedBox(height: 5),
              Bar(value / 100, height: 6),
              const SizedBox(height: 3),
              Text(note, style: T.body(14, pal.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  final String slot;
  final bool preview;
  const _Slot(this.slot, {this.preview = false});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final g = App.I.game;
    final name = {
      'weapon': tr('Senjata', 'Arms', 'Arma', 'Arme', 'Waffen', 'Armas'),
      'shield': tr('Perisai', 'Shield', 'Escudo', 'Bouclier', 'Schild', 'Escudo'),
      'cloak': tr('Jubah', 'Cloak', 'Capa', 'Cape', 'Umhang', 'Capa'),
    }[slot]!;
    final mine = Game.gear.where((x) => x.slot == slot && g.owned.contains(x.id)).toList();
    final worn = g.gearOf(g.equipped(slot));
    void change() {
      final i = mine.indexWhere((x) => x.id == worn?.id);
      g.equip(slot, mine[(i + 1) % mine.length].id);
      App.I.changed();
    }

    final changeLabel = tr(
      'Ganti $name',
      'Change $name',
      'Cambiar $name',
      'Changer $name',
      '$name wechseln',
      'Trocar $name',
    );
    if (preview) {
      if (worn == null) return const SizedBox.shrink();
      final badge = Container(
        width: 49,
        height: 49,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(colors: [Gilt.jade, Gilt.pine]),
          border: Border.all(color: Gilt.amber, width: 1.5),
          boxShadow: const [
            BoxShadow(color: Gilt.bronze, spreadRadius: 1),
            BoxShadow(color: Color(0x45000000), blurRadius: 6),
          ],
        ),
        child: AnimatedSwitcher(
          duration: Dur.of(Dur.pop, Look.of(context).calm),
          child: Art(worn.id, key: ValueKey(worn.id), size: 38),
        ),
      );
      if (mine.length < 2) return Semantics(label: worn.name, child: badge);
      return Press(onTap: change, label: '$changeLabel, ${worn.name}', child: badge);
    }
    final all = Game.gear.where((x) => x.slot == slot).length;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: pal.line)),
      ),
      child: Row(
        children: [
          if (worn != null) ...[
            AnimatedSwitcher(
              duration: Dur.of(Dur.pop, Look.of(context).calm),
              child: Art(worn.id, key: ValueKey(worn.id), size: 43),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(
                    '$name · ${mine.length} dari $all',
                    '$name · ${mine.length} of $all',
                    '$name · ${mine.length} de $all',
                    '$name · ${mine.length} sur $all',
                    '$name · ${mine.length} von $all',
                    '$name · ${mine.length} de $all',
                  ),
                  style: T.body(14.5, pal.muted),
                ),
                Text(
                  worn?.name ?? tr('Belum punya', 'None yet', 'Aún nada', 'Rien encore', 'Noch nichts', 'Nada ainda'),
                  style: T.body(17, worn == null ? pal.muted : pal.ink, w: FontWeight.w500),
                ),
                if (worn != null) Text(worn.from, style: T.body(14, pal.muted)),
              ],
            ),
          ),
          if (mine.length > 1)
            Press(
              onTap: change,
              label: changeLabel,
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: pal.ink, width: 1.5),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  tr('Ganti', 'Change', 'Cambiar', 'Changer', 'Wechseln', 'Trocar'),
                  style: T.body(15.5, pal.ink, w: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class LevelOrnament extends StatelessWidget {
  final int level;
  const LevelOrnament(this.level, {super.key});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    return ExcludeSemantics(
      child: SizedBox(
        height: 14,
        width: double.infinity,
        child: CustomPaint(painter: _OrnamentPainter((level ~/ 5).clamp(1, 5), pal.gold)),
      ),
    );
  }
}

class _OrnamentPainter extends CustomPainter {
  final int tier;
  final Color gold;
  const _OrnamentPainter(this.tier, this.gold);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = gold
      ..strokeWidth = 1.2;
    final y = size.height / 2, w = size.width * .48, x0 = 0.0, x1 = w;
    canvas.translate((size.width - w) / 2, 0);
    canvas.drawLine(Offset(x0, y), Offset(x1, y), p);
    if (tier >= 2) canvas.drawLine(Offset(x0 + 6, y + 3), Offset(x1 - 6, y + 3), p..strokeWidth = 0.7);
    void lozenge(double cx, double r) {
      final path = Path()
        ..moveTo(cx, y - r)
        ..lineTo(cx + r, y)
        ..lineTo(cx, y + r)
        ..lineTo(cx - r, y)
        ..close();
      canvas.drawPath(path, Paint()..color = gold);
    }

    if (tier >= 3) lozenge(w / 2, 4.5);
    if (tier >= 4) {
      lozenge(x0 + 3, 3);
      lozenge(x1 - 3, 3);
    }
    if (tier >= 5) {
      for (var i = 1; i < 6; i++) {
        canvas.drawCircle(Offset(w / 2 + i * 10, y - 4), 0.9, Paint()..color = gold);
        canvas.drawCircle(Offset(w / 2 - i * 10, y - 4), 0.9, Paint()..color = gold);
      }
    }
  }

  @override
  bool shouldRepaint(_OrnamentPainter o) => o.tier != tier || o.gold != gold;
}
