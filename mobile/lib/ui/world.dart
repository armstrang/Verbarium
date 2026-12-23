/// The world and its kingdoms. Negeri opens on a painted map of the five kingdoms, alive (clouds, birds, waves,
/// the mill, the lighthouse, snow on the peaks); tapping a kingdom flies into it through the clouds and lands on
/// its road: seven places, one per title, drawn as far as the learner has come. The ladder of titles has its own
/// page. With calm motion the map stands still and the flight is a plain fade.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/lang.dart';
import '../data/deck.dart';
import '../engine/engine.dart';
import 'banner.dart';
import 'crest.dart';
import 'pixel.dart';
import 'realm.dart' show SourcesPage;
import 'root.dart';
import 'run.dart' show runRoute, stageName, RunScreen, RunKind;
import 'motion.dart';
import 'guild.dart' show GuildCard;
import 'law.dart' show LawCard;
import 'art.dart';
import 'theme.dart';
import 'widgets.dart';

/// the seven places on each kingdom's road, Peasant to King; proper names, the same in every language
const placeNames = <String, List<String>>{
  'en': ['Hamlet', 'Old Bridge', 'Iron Pass', 'Stone Hall', 'Silver Ford', 'Mist Tower', 'Crown Keep'],
  'de': ['Kieselweiler', 'Holzbrück', 'Eisenpass', 'Steinhalle', 'Silberfurt', 'Nebelhorn', 'Grauburg'],
  'es': [
    'Aldea del Sol',
    'Puente Viejo',
    'Paso de Hierro',
    'Salón de Piedra',
    'Vado de Plata',
    'Torre del Viento',
    'Alcázar de Oro',
  ],
  'fr': [
    'Hameau des Vignes',
    'Pont du Moulin',
    'Col de Fer',
    'Salle de Pierre',
    'Gué d’Argent',
    'Tour des Brumes',
    'Château Beaumarais',
  ],
  'pt': [
    'Vila da Praia',
    'Ponte Velha',
    'Passo do Ferro',
    'Salão de Pedra',
    'Vau de Prata',
    'Torre do Farol',
    'Paço de Alvamar',
  ],
};

/// where each kingdom lies on the world map (390 × 282), and the part of the map a tap on it covers
const _spot = <String, Offset>{
  'en': Offset(197, 142),
  'de': Offset(208, 66),
  'fr': Offset(80, 175),
  'es': Offset(190, 229),
  'pt': Offset(300, 175),
};
const _hit = <String, Rect>{
  'de': Rect.fromLTWH(40, 18, 290, 80),
  'en': Rect.fromLTWH(142, 102, 108, 96),
  'fr': Rect.fromLTWH(22, 100, 116, 162),
  'es': Rect.fromLTWH(130, 200, 124, 76),
  'pt': Rect.fromLTWH(254, 104, 130, 160),
};

// ---------------------------------------------------------------------------- the Negeri tab

class RealmWorld extends StatefulWidget {
  const RealmWorld({super.key});

  @override
  State<RealmWorld> createState() => _RealmWorldState();
}

class _RealmWorldState extends State<RealmWorld> with TickerProviderStateMixin {
  late final AnimationController _zoom = AnimationController(vsync: this, duration: Dur.zoom);
  String _target = 'en';
  bool _flying = false;

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  Future<void> _go(String code) async {
    if (_flying) return;
    final calm = Look.of(context).calm;
    App.I.sfx('page');
    setState(() {
      _target = code;
      _flying = true;
    });
    final changed = code != App.I.realm;
    final travel = App.I.chooseRealm(code);
    if (!calm) await _zoom.forward(from: 0);
    await travel;
    if (!mounted) return;
    // a kingdom entered anew shows its arms first
    if (changed) await showCrest(context, code);
    if (!mounted) return;
    await Navigator.of(context).push(_cloudRoute(const KingdomScreen(), calm));
    if (!mounted) return;
    _zoom.value = 0;
    setState(() => _flying = false);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final app = App.I;
    return TabBody(
      cover: StoryCover(
        day: 'dawn',
        night: 'dusk',
        jewel: garbTint(app.game.job.garb),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xe80a2622), Color(0xba0a2622), Colors.transparent],
              stops: [0, .5, 1],
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Label(
                      tr('Negeri', 'The realm', 'El reino', 'Le royaume', 'Das Reich', 'O reino'),
                      color: Gilt.light,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      tr(
                        'Pilih kerajaan',
                        'Choose a kingdom',
                        'Elige un reino',
                        'Choisis un royaume',
                        'Wähle ein Königreich',
                        'Escolha um reino',
                      ),
                      style: T.display(31, Gilt.paper),
                    ),
                    if (app.engine.streak > 0) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(Icons.local_fire_department_rounded, color: Gilt.amber, size: 17),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              tr(
                                '${app.engine.streak} hari',
                                '${app.engine.streak} days',
                                '${app.engine.streak} días',
                                '${app.engine.streak} jours',
                                '${app.engine.streak} Tage',
                                '${app.engine.streak} dias',
                              ),
                              style: T.body(15, Gilt.light, w: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Art('compass', size: 84),
            ],
          ),
        ),
      ),
      children: [
        const SizedBox(height: 24),
        Rise(
          child: AspectRatio(
            aspectRatio: 390 / 282,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LayoutBuilder(
                builder: (context, box) {
                  final k = box.maxWidth / 390;
                  final at = _spot[_target]!;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) {
                      final p = d.localPosition / k;
                      for (final e in _hit.entries) {
                        if (e.value.contains(p)) {
                          _go(e.key);
                          return;
                        }
                      }
                    },
                    child: AnimatedBuilder(
                      animation: _zoom,
                      builder: (context, child) {
                        final z = Curves.easeInCubic.transform(_zoom.value);
                        return Opacity(
                          opacity: 1 - z * 0.85,
                          child: Transform(
                            alignment: Alignment((at.dx / 390) * 2 - 1, (at.dy / 282) * 2 - 1),
                            transform: Matrix4.diagonal3Values(1 + z * 2.6, 1 + z * 2.6, 1),
                            child: child,
                          ),
                        );
                      },
                      child: Semantics(
                        label: tr(
                          'Peta dunia: Grauwacht di utara, Beaumarais di barat, Valdoro di selatan, Alvamar di timur, Aldmere di tengah. Ketuk satu kerajaan.',
                          'World map: Grauwacht in the north, Beaumarais in the west, Valdoro in the south, Alvamar in the east, Aldmere in the middle. Tap a kingdom.',
                          'Mapa del mundo: Grauwacht al norte, Beaumarais al oeste, Valdoro al sur, Alvamar al este, Aldmere en el centro. Toca un reino.',
                          'Carte du monde : Grauwacht au nord, Beaumarais à l’ouest, Valdoro au sud, Alvamar à l’est, Aldmere au centre. Touche un royaume.',
                          'Weltkarte: Grauwacht im Norden, Beaumarais im Westen, Valdoro im Süden, Alvamar im Osten, Aldmere in der Mitte. Tippe auf ein Königreich.',
                          'Mapa do mundo: Grauwacht ao norte, Beaumarais a oeste, Valdoro ao sul, Alvamar a leste, Aldmere no centro. Toque num reino.',
                        ),
                        child: WorldMap(here: app.realm),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            'Ketuk wilayah atau lambang untuk masuk',
            'Tap a land or a crest to enter',
            'Toca una tierra o un escudo para entrar',
            'Touche une terre ou un blason pour entrer',
            'Tippe auf ein Land oder ein Wappen, um einzutreten',
            'Toque numa terra ou num brasão para entrar',
          ),
          style: T.body(14, pal.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Rise(child: TitleRoll(onEnter: _go)),
      ],
    );
  }
}

/// a page that comes in through a wall of cloud
Route<void> _cloudRoute(Widget page, bool calm) => PageRouteBuilder<void>(
  transitionDuration: calm ? Dur.enter : Dur.travelIn,
  reverseTransitionDuration: calm ? Dur.out : Dur.slow,
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (context, a, _, child) {
    if (calm) return FadeTransition(opacity: a, child: child);
    final land = CurvedAnimation(
      parent: a,
      curve: const Interval(0.35, 1, curve: Curves.easeOutCubic),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          opacity: land,
          child: ScaleTransition(scale: Tween(begin: 1.25, end: 1.0).animate(land), child: child),
        ),
        IgnorePointer(
          child: AnimatedBuilder(
            animation: a,
            builder: (context, _) => CustomPaint(painter: _CloudPainter(a.value, a.status == AnimationStatus.reverse)),
          ),
        ),
      ],
    );
  },
);

class _CloudPainter extends CustomPainter {
  final double t;
  final bool back;
  _CloudPainter(this.t, this.back);

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    // a white flash that peaks while the clouds rush past
    final flash = sin(pi * t).clamp(0.0, 1.0);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFCFBF7).withValues(alpha: flash * 0.92));
    if (back) return;
    final c = size.center(Offset.zero);
    const dirs = [(-1.0, -0.8), (1.0, -0.8), (-1.1, 0.2), (1.1, 0.2), (-0.7, 1.0), (0.7, 1.0), (0.0, -1.2), (0.0, 1.2)];
    for (final (i, d) in dirs.indexed) {
      final s = (t * 1.25 - i * 0.04).clamp(0.0, 1.0);
      if (s <= 0) continue;
      final r = size.shortestSide * (0.18 + s * 0.9);
      final p = c + Offset(d.$1, d.$2) * size.shortestSide * s * 0.8;
      final a = (sin(pi * s) * 0.95).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = (i.isEven ? const Color(0xFFFCFBF7) : const Color(0xFFEAE6DA)).withValues(alpha: a);
      _cloud(canvas, p, r, paint);
    }
  }

  static void _cloud(Canvas canvas, Offset p, double r, Paint paint) {
    canvas.drawCircle(p, r * 0.5, paint);
    canvas.drawCircle(p + Offset(-r * 0.45, r * 0.12), r * 0.36, paint);
    canvas.drawCircle(p + Offset(r * 0.45, r * 0.1), r * 0.4, paint);
    canvas.drawCircle(p + Offset(r * 0.1, -r * 0.3), r * 0.38, paint);
  }

  @override
  bool shouldRepaint(_CloudPainter old) => old.t != t;
}

/// The roll of titles, the way into every kingdom: the five arms side by side, each with the title held there, the
/// kingdom's name and the words met; the kingdom being played is framed in gold. Whoever is King in three kingdoms
/// is named Emperor, an honour only: it changes no memory, rank or trial.
class TitleRoll extends StatelessWidget {
  /// a tap on a kingdom's arms; null in a picture of the roll
  final void Function(String code)? onEnter;
  const TitleRoll({super.key, this.onEnter});

  /// Kings needed for the Emperor
  static const forEmperor = 3;

  static int kings(App app) => Kingdom.all.where((k) => app.standing(k.code).rank >= Engine.maxRank).length;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final app = App.I;
    final n = kings(app);
    final emperor = n >= forEmperor;
    Widget cell(Kingdom k) {
      final st = app.standing(k.code);
      final here = k.code == app.realm;
      final started = st.seen > 0 || here;
      final words = tr(
        '${st.seen} kata',
        '${st.seen} words',
        '${st.seen} palabras',
        '${st.seen} mots',
        '${st.seen} Wörter',
        '${st.seen} palavras',
      );
      final fresh = tr('belum dimulai', 'not begun', 'sin empezar', 'pas commencé', 'nicht begonnen', 'não iniciado');
      return Expanded(
        child: Press(
          label: '${k.name}, ${k.language}, ${started ? rankNames[st.rank] : fresh}',
          onTap: onEnter == null ? null : () => onEnter!(k.code),
          child: AnimatedContainer(
            duration: Dur.enter,
            padding: const EdgeInsets.fromLTRB(2, 10, 2, 10),
            decoration: BoxDecoration(
              color: here ? pal.gold.withValues(alpha: pal.dark ? .16 : .1) : null,
              border: Border.all(color: here ? pal.gold : Colors.transparent, width: 2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Opacity(opacity: started ? 1 : .42, child: KingdomArms(k.code, height: 58)),
                const SizedBox(height: 4),
                Text(
                  started ? rankNames[st.rank] : '—',
                  style: T.body(13, started ? pal.ink : pal.muted, w: FontWeight.w800),
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                ),
                Text(
                  k.name,
                  style: T.body(11.5, pal.muted, w: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                ),
                Text(
                  started ? words : fresh,
                  style: T.body(10.5, pal.muted, height: 1.15),
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
                if (here) ...[
                  const SizedBox(height: 2),
                  Text(
                    tr('DI SINI', 'HERE', 'AQUÍ', 'ICI', 'HIER', 'AQUI'),
                    style: T.body(9.5, pal.gold, w: FontWeight.w800).copyWith(letterSpacing: 1.2),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 12, 6, 10),
      decoration: BoxDecoration(
        color: pal.field,
        border: Border.all(color: emperor ? pal.gold : pal.line, width: emperor ? 2 : 1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Label(
            tr(
              'Gulungan gelar',
              'Roll of titles',
              'Rollo de títulos',
              'Rouleau des titres',
              'Rolle der Titel',
              'Rolo de títulos',
            ),
          ),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final k in Kingdom.all) cell(k)]),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
            child: Container(
              padding: const EdgeInsets.only(top: 10),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: pal.line)),
              ),
              child: Row(
                children: [
                  Icon(Icons.workspace_premium_outlined, size: 22, color: pal.gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Emperor',
                          style: emperor ? T.display(22, pal.gold) : T.body(14, pal.ink, w: FontWeight.w800),
                        ),
                        Text(
                          tr(
                            'King di $forEmperor negeri · $n dari $forEmperor',
                            'King in $forEmperor kingdoms · $n of $forEmperor',
                            'King en $forEmperor reinos · $n de $forEmperor',
                            'King dans $forEmperor royaumes · $n sur $forEmperor',
                            'King in $forEmperor Königreichen · $n von $forEmperor',
                            'King em $forEmperor reinos · $n de $forEmperor',
                          ),
                          style: T.body(12.5, pal.muted),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 84,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: min(n, forEmperor) / forEmperor,
                        minHeight: 6,
                        backgroundColor: pal.deep,
                        color: pal.gold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// where the learner is: the kingdom's name and language, on Today and over the learning screen. A tap opens Negeri,
/// a long press offers all five kingdoms at once.
class KingdomName extends StatelessWidget {
  /// false on the learning screen: there it only says where you are
  final bool active;
  final bool overArt;
  const KingdomName({super.key, this.active = true, this.overArt = false});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final k = App.I.kingdom;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // the arms travel with the learner from Today to the desk
        Hero(tag: 'arms-here', child: KingdomArms(k.code, height: 26)),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '${k.name} · ${k.language}',
            style: T.body(
              active ? 15 : 13.5,
              overArt
                  ? Gilt.paper
                  : active
                  ? pal.ink
                  : pal.muted,
              w: FontWeight.w700,
            ),
            maxLines: overArt ? 2 : 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (active) Icon(Icons.unfold_more, size: 18, color: overArt ? Gilt.amber : pal.muted),
      ],
    );
    if (!active) {
      return Semantics(
        label: '${k.name}, ${k.language}',
        child: ExcludeSemantics(child: row),
      );
    }
    return Press(
      label: '${k.name}, ${k.language}',
      onTap: () => Shell.tab.value = 1,
      onLongPress: () => pickKingdom(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: row),
      ),
    );
  }
}

/// the five kingdoms at once (a long press on the kingdom's name): going to one shows its arms
Future<void> pickKingdom(BuildContext context) async {
  final look = Look.of(context);
  final app = App.I;
  final code = await showDialog<String>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (ctx) => Look(
      pal: look.pal,
      rank: look.rank,
      calm: look.calm,
      child: Dialog(
        backgroundColor: look.pal.bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(3),
          side: BorderSide(color: look.pal.ink, width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Text(
                  tr(
                    'Pindah negeri',
                    'Change kingdom',
                    'Cambiar de reino',
                    'Changer de royaume',
                    'Königreich wechseln',
                    'Mudar de reino',
                  ),
                  style: T.display(24, look.pal.ink),
                ),
              ),
              for (final k in Kingdom.all)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: KingdomRow(k, onTap: () => Navigator.of(ctx).pop(k.code)),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  if (code == null || code == app.realm || !context.mounted) return;
  await app.chooseRealm(code);
  if (!context.mounted) return;
  await showCrest(context, code);
}

/// one kingdom in the list under the map: its arms, its language, where the learner stands in it
class KingdomRow extends StatelessWidget {
  final Kingdom k;
  final VoidCallback onTap;
  const KingdomRow(this.k, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final app = App.I;
    final here = k.code == app.realm;
    final st = app.standing(k.code);
    return Press(
      label: k.name,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Dur.enter,
        padding: EdgeInsets.symmetric(horizontal: here ? 11 : 12, vertical: here ? 8 : 9),
        decoration: BoxDecoration(
          color: pal.field,
          border: Border.all(color: here ? Color(k.tint) : pal.line, width: here ? 2 : 1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            KingdomArms(k.code, height: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(k.name, style: T.display(20, pal.ink)),
                  Text(
                    st.seen == 0
                        ? '${k.language} · ${tr('belum dimulai', 'not started', 'sin empezar', 'pas commencé', 'nicht begonnen', 'não começado')}'
                        : '${k.language} · ${rankNames[st.rank]} · ${tr('${st.seen} kata', '${st.seen} words', '${st.seen} palabras', '${st.seen} mots', '${st.seen} Wörter', '${st.seen} palavras')}',
                    style: T.body(14, pal.muted),
                  ),
                ],
              ),
            ),
            Text(
              here
                  ? tr('Lanjut', 'Go on', 'Seguir', 'Continuer', 'Weiter', 'Continuar')
                  : (st.seen == 0
                        ? tr('Masuk', 'Enter', 'Entrar', 'Entrer', 'Betreten', 'Entrar')
                        : tr('Lanjut', 'Go on', 'Seguir', 'Continuer', 'Weiter', 'Continuar')),
              style: T.body(14, here ? pal.good : pal.muted, w: here ? FontWeight.w700 : FontWeight.w400),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------- the world map

/// Zoom and hit testing both use the same atlas coordinates as the pins.
/// The landscape and heraldry are cached independently of the light motes.
class WorldMap extends StatelessWidget {
  final String here;
  const WorldMap({super.key, required this.here});
  @override
  Widget build(BuildContext context) {
    final night = Look.of(context).pal.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: FittedBox(
            fit: BoxFit.fill,
            child: SizedBox(
              width: 390,
              height: 282,
              child: Stack(
                children: [
                  const Positioned.fill(child: Art('chart', fit: BoxFit.fill)),
                  if (night) const Positioned.fill(child: ColoredBox(color: Color(0x55081626))),
                  for (final pin in _spot.entries)
                    Positioned(
                      left: pin.value.dx - 31,
                      top: pin.value.dy - 31,
                      width: 62,
                      height: 62,
                      child: Center(
                        child: Container(
                          width: here == pin.key ? 55 : 41,
                          height: here == pin.key ? 55 : 41,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Gilt.evergreen,
                            border: Border.all(color: here == pin.key ? Gilt.paper : Gilt.amber, width: 2),
                            boxShadow: [
                              const BoxShadow(offset: Offset(0, 4), color: Color(0x780d1916), blurRadius: 5),
                              if (here == pin.key) const BoxShadow(color: Gilt.amber, blurRadius: 10, spreadRadius: 4),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: KingdomArms(pin.key, height: here == pin.key ? 41 : 30),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const Embers(),
      ],
    );
  }
}

// ---------------------------------------------------------------------------- a kingdom's road

/// The kingdom being played, from close: its road of seven places, the learner on it, what is held and what lies
/// ahead, the guard of the road, the way on.
class KingdomScreen extends StatelessWidget {
  const KingdomScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final app = App.I;
    final e = app.engine;
    final k = app.kingdom;
    final rank = e.rank;
    final places = placeNames[k.code]!;
    final next = min(rank + 1, Engine.maxRank);
    final share = rank >= Engine.maxRank ? 1.0 : e.stat(next).share;
    askViaOnce(context);
    return Leaf(
      padding: EdgeInsets.zero,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 390 / 340,
                child: KingdomRoad(code: k.code, rank: rank, share: share, places: places),
              ),
              Positioned(
                left: 12,
                top: MediaQuery.paddingOf(context).top + 10,
                child: Press(
                  label: tr(
                    'Kembali ke peta',
                    'Back to the map',
                    'Volver al mapa',
                    'Retour à la carte',
                    'Zurück zur Karte',
                    'Voltar ao mapa',
                  ),
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFCFBF7),
                      border: Border.all(color: const Color(0xFFCFC9BA)),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.arrow_back, size: 18, color: Color(0xFF1C1B19)),
                        const SizedBox(width: 6),
                        Text(
                          tr('Peta', 'Map', 'Mapa', 'Carte', 'Karte', 'Mapa'),
                          style: T.body(15, const Color(0xFF1C1B19)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    // the arms go with the learner from the kingdom's page to the desk, as they do from Today
                    Hero(tag: 'arms-here', child: KingdomArms(k.code, height: 34)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(k.name, style: T.display(30, pal.ink))),
                    if (k.code == 'en') Text(k.language, style: T.body(15, pal.muted)) else BannerPill(k),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _Tile(tr('Gelar', 'Title', 'Título', 'Titre', 'Titel', 'Título'), rankNames[rank], display: true),
                    const SizedBox(width: 8),
                    _Tile(
                      tr('Kata', 'Words', 'Palabras', 'Mots', 'Wörter', 'Palavras'),
                      '${e.seenTotal}',
                      sub: ' / ${app.deck.words.length}',
                    ),
                    const SizedBox(width: 8),
                    _Tile(
                      tr('Ulangan hari ini', 'Due today', 'Para hoy', 'À revoir', 'Heute fällig', 'Para hoje'),
                      '${e.dueWords().length}',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                for (var i = 0; i <= Engine.maxRank; i++)
                  Rise(delay: Dur.step * i, child: _PlaceRow(i, rank, places[i])),
                const SizedBox(height: 16),
                const FightCard(),
                const SizedBox(height: 12),
                const GuildCard(),
                const SizedBox(height: 12),
                // the kingdom's laws: its grammar, Decree by Decree
                const LawCard(),
                const SizedBox(height: 16),
                InkButton(
                  rank >= Engine.maxRank
                      ? tr(
                          'Ulang kata',
                          'Review words',
                          'Repasar palabras',
                          'Réviser des mots',
                          'Wörter wiederholen',
                          'Revisar palavras',
                        )
                      : (e.seenTotal == 0
                            ? tr(
                                'Mulai di ${k.name}',
                                'Begin in ${k.name}',
                                'Empezar en ${k.name}',
                                'Commencer à ${k.name}',
                                'In ${k.name} beginnen',
                                'Começar em ${k.name}',
                              )
                            : tr(
                                'Lanjut belajar',
                                'Keep learning',
                                'Seguir aprendiendo',
                                'Continuer',
                                'Weiterlernen',
                                'Continuar aprendendo',
                              )),
                  onTap: () => runFrom(context, const RunScreen(kind: RunKind.learn)),
                ),
                const SizedBox(height: 8),
                Press(
                  onTap: () => Navigator.of(context).push(runRoute(const LadderPage())),
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    child: Text(
                      tr(
                        'Tangga gelar',
                        'The ladder of titles',
                        'La escala de títulos',
                        'L’échelle des titres',
                        'Die Titelleiter',
                        'A escada de títulos',
                      ),
                      style: T.body(16, pal.ink, w: FontWeight.w500).copyWith(decoration: TextDecoration.underline),
                    ),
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

class _Tile extends StatelessWidget {
  final String label, value, sub;
  final bool display;
  const _Tile(this.label, this.value, {this.sub = '', this.display = false});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: pal.field,
          border: Border.all(color: pal.line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: T.body(12.5, pal.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: value,
                      style: display ? T.display(19, pal.ink) : T.body(19, pal.ink, w: FontWeight.w700),
                    ),
                    if (sub.isNotEmpty) TextSpan(text: sub, style: T.body(12.5, pal.muted)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// one place on the road: held, being won, or still shut
class _PlaceRow extends StatelessWidget {
  final int i, rank;
  final String name;
  const _PlaceRow(this.i, this.rank, this.name);

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final e = App.I.engine;
    final held = i <= rank, winning = i == rank + 1;
    final st = i == 0 ? null : e.stat(i);
    final status = held
        ? tr('Dikuasai', 'Held', 'Dominado', 'Conquis', 'Gehalten', 'Conquistado')
        : (winning
              ? (st!.seen > 0
                    ? tr('Sedang direbut', 'Being won', 'En conquista', 'En cours', 'Wird erobert', 'Em conquista')
                    : tr('Mulai di sini', 'Start here', 'Empieza aquí', 'Commence ici', 'Hier beginnen', 'Comece aqui'))
              : tr('Terkunci', 'Locked', 'Cerrado', 'Fermé', 'Gesperrt', 'Fechado'));
    final tint = pal.tincture(i);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: held ? tint : (winning ? pal.field : pal.line),
              border: Border.all(color: held ? pal.ink : (winning ? tint : pal.muted), width: 2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: T.body(
                    15.5,
                    held || winning ? pal.ink : pal.muted,
                    w: winning ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
                Text('${rankNames[i]} · CEFR ${Engine.ranks[i].cefr} · $status', style: T.body(12.5, pal.muted)),
              ],
            ),
          ),
          if (st != null) ...[
            const SizedBox(width: 8),
            SizedBox(width: 72, child: Bar(st.share, height: 6, color: tint)),
            SizedBox(
              width: 70,
              child: Text('${st.solid}/${st.total}', textAlign: TextAlign.right, style: T.body(12.5, pal.muted)),
            ),
          ],
        ],
      ),
    );
  }
}

/// The road of a kingdom painted in its own country, the seven places on it, the road drawn as far as the learner
/// has come, the learner standing there and the castle of the King at the end.
class KingdomRoad extends StatefulWidget {
  final String code;
  final int rank;
  final double share;
  final List<String> places;
  const KingdomRoad({super.key, required this.code, required this.rank, required this.share, required this.places});

  @override
  State<KingdomRoad> createState() => _KingdomRoadState();
}

class _KingdomRoadState extends State<KingdomRoad> with TickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(vsync: this, duration: Dur.draw);
  late final AnimationController _life = AnimationController(vsync: this, duration: Dur.life);

  static const pts = [
    Offset(60, 322),
    Offset(260, 294),
    Offset(110, 262),
    Offset(285, 226),
    Offset(110, 190),
    Offset(285, 154),
    Offset(225, 104),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Look.of(context).calm) {
      _draw.value = 1;
      _life.stop();
    } else {
      if (_draw.value == 0) Future.delayed(Dur.slow, () => mounted ? _draw.forward() : null);
      if (!_life.isAnimating) _life.repeat();
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final rank = widget.rank;
    final cur = min(rank, Engine.maxRank);
    final hero = pts[cur];
    final foe = rank < Engine.maxRank ? pts[rank + 1] : null;
    final en = App.I.game.enemy;
    final g = App.I.game;
    return LayoutBuilder(
      builder: (context, box) {
        final k = box.maxWidth / 390;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_draw, _life]),
                  builder: (context, _) => CustomPaint(
                    painter: _RoadPainter(
                      widget.code,
                      Color(Kingdom.of(widget.code).tint),
                      rank,
                      widget.share,
                      Curves.easeOutCubic.transform(_draw.value),
                      _life.value * 30,
                      widget.places,
                      pal.dark,
                    ),
                  ),
                ),
              ),
            ),
            // the fog of waiting reviews over the kingdom being played: thicker as they pile up
            if (widget.code == App.I.realm && App.I.engine.dueCount > 20)
              Positioned.fill(
                child: IgnorePointer(
                  // its own layer: the drifting fog repaints every frame, the road under it does not
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _life,
                      builder: (context, _) => CustomPaint(
                        painter: FogPainter(
                          (App.I.engine.dueCount / Engine.gateShut).clamp(0.0, 1.0),
                          Look.of(context).calm ? 0 : _life.value,
                          pal.bg,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (foe != null && en != null)
              Positioned(
                // the guard stands just short of the place it keeps, on the side away from its name
                left: (foe.dx > 200 ? foe.dx + 2 : foe.dx - 48) * k,
                top: (foe.dy - 44) * k,
                child: EnemySprite(sprite: en.sprite, tone: en.tone, size: (en.boss ? 46 : 38) * k),
              ),
            Positioned(
              left: (hero.dx - 18) * k,
              top: (hero.dy - 46) * k,
              child: HeroSprite(
                jobId: g.job.id,
                garb: g.job.garb,
                tier: g.job.tier,
                weapon: g.tone('weapon'),
                shield: g.tone('shield'),
                cloak: g.tone('cloak'),
                livery: App.I.livery,
                size: 36 * k,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// banks of fog drifting slowly over the land; [amount] 0–1 sets how many and how thick
class FogPainter extends CustomPainter {
  final double amount, t;
  final Color tint;
  FogPainter(this.amount, this.t, this.tint);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(41);
    final n = (4 + 10 * amount).round();
    final blur = Paint()
      ..color = tint.withValues(alpha: 0.25 + 0.45 * amount)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    for (var i = 0; i < n; i++) {
      final x = (r.nextDouble() * 1.3 - 0.15 + 0.04 * sin(2 * pi * (t + i / n))) * size.width;
      final y = r.nextDouble() * size.height;
      final w = (0.25 + 0.3 * r.nextDouble()) * size.width;
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: w, height: w * 0.35), blur);
    }
  }

  @override
  bool shouldRepaint(FogPainter o) => o.amount != amount || o.t != t || o.tint != tint;
}

class _RoadPainter extends CustomPainter {
  final String code;
  final Color accent;
  final int rank;
  final double share, drawn, s;
  final List<String> places;
  final bool night;
  _RoadPainter(this.code, this.accent, this.rank, this.share, this.drawn, this.s, this.places, this.night);

  static Path road() => Path()
    ..moveTo(60, 322)
    ..cubicTo(160, 318, 250, 310, 260, 294)
    ..cubicTo(270, 278, 120, 280, 110, 262)
    ..cubicTo(100, 244, 275, 244, 285, 226)
    ..cubicTo(295, 208, 120, 208, 110, 190)
    ..cubicTo(100, 172, 275, 172, 285, 154)
    ..cubicTo(295, 136, 225, 134, 225, 104)
    ..lineTo(225, 82);

  Paint fill(int c) => Paint()..color = Color(c);
  Paint stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;
  double osc(double period, [double phase = 0]) => sin(2 * pi * (s / period + phase));

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 390;
    canvas.save();
    canvas.scale(k);
    _country(canvas);
    final path = road();
    final metric = path.computeMetrics().first;
    // the whole road, dotted
    var d = 0.0;
    final dot = stroke(const Color(0xFF8A8477), 3);
    while (d < metric.length) {
      canvas.drawPath(metric.extractPath(d, d + 2), dot);
      d += 8;
    }
    // the part already walked, in the kingdom's colour
    final frac = rank >= Engine.maxRank ? 1.0 : ((rank + share) / Engine.maxRank).clamp(0.0, 1.0);
    final upTo = metric.length * 0.94 * frac * drawn;
    if (upTo > 0) canvas.drawPath(metric.extractPath(0, upTo), stroke(accent, 4));
    _castle(canvas);
    const pts = _KingdomRoadState.pts;
    for (var i = 0; i < pts.length; i++) {
      final held = i <= rank, winning = i == rank + 1;
      if (winning) {
        final p = (s % 2.4) / 2.4;
        canvas.drawCircle(pts[i], 9 + p * 12, stroke(accent.withValues(alpha: 1 - p), 2.5));
      }
      canvas.drawCircle(pts[i], 8, fill(held ? accent.toARGB32() : (winning ? 0xFFFCFBF7 : 0xFFCFC9BA)));
      canvas.drawCircle(
        pts[i],
        8,
        stroke(held ? const Color(0xFF1C1B19) : (winning ? accent : const Color(0xFF8A8477)), 2),
      );
      final right = pts[i].dx > 200;
      final tp = TextPainter(
        text: TextSpan(
          children: [
            TextSpan(
              text: '${places[i]}\n',
              style: TextStyle(
                fontFamily: 'Fell',
                fontSize: 13.5,
                color: held || winning ? const Color(0xFF1C1B19) : const Color(0xFF5C574D),
              ),
            ),
            TextSpan(
              text: rankNames[i],
              style: const TextStyle(fontFamily: 'Alegreya', fontSize: 11, color: Color(0xFF5C574D)),
            ),
          ],
        ),
        textAlign: right ? TextAlign.right : TextAlign.left,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 140);
      final o = right ? Offset(pts[i].dx - 16 - tp.width, pts[i].dy - 12) : Offset(pts[i].dx + 16, pts[i].dy - 12);
      final halo = RRect.fromRectAndRadius((o & tp.size).inflate(2), const Radius.circular(3));
      canvas.drawRRect(halo, fill(0xB3F5F2EA));
      tp.paint(canvas, o);
    }
    if (night) canvas.drawRect(const Rect.fromLTWH(0, 0, 390, 340), fill(0x2A101820));
    canvas.restore();
  }

  void _castle(Canvas c) {
    for (final r in const [
      Rect.fromLTWH(205, 44, 40, 28),
      Rect.fromLTWH(198, 36, 12, 36),
      Rect.fromLTWH(240, 36, 12, 36),
    ]) {
      c.drawRect(r, fill(0xFFFCFBF7));
      c.drawRect(r, stroke(const Color(0xFF1C1B19), 1.4)..strokeCap = StrokeCap.butt);
    }
    for (final x in const [198.0, 240.0]) {
      for (var i = 0; i < 3; i++) {
        c.drawRect(Rect.fromLTWH(x + i * 4.5, 33, 2.5, 3), fill(0xFF1C1B19));
      }
    }
    c.drawPath(
      Path()
        ..moveTo(220, 72)
        ..lineTo(220, 63)
        ..arcToPoint(const Offset(230, 63), radius: const Radius.circular(5))
        ..lineTo(230, 72)
        ..close(),
      fill(0xFF1C1B19),
    );
    c.drawLine(const Offset(225, 44), const Offset(225, 22), stroke(const Color(0xFF1C1B19), 1.4));
    final w = osc(1.6) * 1.8;
    c.drawPath(
      Path()
        ..moveTo(225.7, 22)
        ..quadraticBezierTo(234, 22 + w, 241, 22)
        ..lineTo(237, 27)
        ..lineTo(241, 32)
        ..quadraticBezierTo(234, 32 + w, 225.7, 32)
        ..close(),
      Paint()..color = accent,
    );
  }

  void _country(Canvas c) {
    switch (code) {
      case 'de':
        c.drawRect(const Rect.fromLTWH(0, 0, 390, 340), fill(0xFFE2E3E6));
        final m = Path()..moveTo(0, 150);
        for (final (x, y) in const [
          (50.0, 70.0),
          (90.0, 120.0),
          (150.0, 30.0),
          (210.0, 110.0),
          (260.0, 50.0),
          (320.0, 120.0),
          (360.0, 80.0),
          (390.0, 110.0),
        ]) {
          m.lineTo(x, y);
        }
        m
          ..lineTo(390, 340)
          ..lineTo(0, 340)
          ..close();
        c.drawPath(m, fill(0xFF9A9488));
        for (final (x, y) in const [(150.0, 30.0), (260.0, 50.0), (50.0, 70.0)]) {
          c.drawPath(
            Path()
              ..moveTo(x - 15, y + 24)
              ..lineTo(x, y)
              ..lineTo(x + 15, y + 24)
              ..lineTo(x + 7, y + 20)
              ..lineTo(x, y + 26)
              ..lineTo(x - 7, y + 20)
              ..close(),
            fill(0xFFFCFBF7),
          );
        }
        c.drawPath(_hill(170, 156, 178, 152), fill(0xFFE6E4DE));
        for (final (x, y) in const [(20.0, 210.0), (34.0, 214.0), (340.0, 230.0), (354.0, 236.0), (300.0, 300.0)]) {
          c.drawPath(
            Path()
              ..moveTo(x, y)
              ..lineTo(x + 9, y - 22)
              ..lineTo(x + 18, y)
              ..close(),
            fill(0xFF4E5A4A),
          );
        }
        for (var i = 0; i < 9; i++) {
          final f = ((s / 6) + i * .11) % 1;
          c.drawCircle(
            Offset(20 + i * 42.0 + osc(3, i * .1) * 4, f * 200),
            1.8,
            fill(0xFFFCFBF7)..color = const Color(0xFFFCFBF7).withValues(alpha: sin(pi * f)),
          );
        }
      case 'fr':
        c.drawRect(const Rect.fromLTWH(0, 0, 390, 340), fill(0xFFE9E4EC));
        c.drawPath(_hill(110, 90, 116, 96), fill(0xFFE6E1DA));
        final r = Path()
          ..moveTo(390, 120)
          ..cubicTo(330, 150, 360, 200, 300, 230)
          ..cubicTo(240, 260, 200, 300, 120, 340);
        c.drawPath(r, stroke(const Color(0xFF7F9AA0), 6));
        for (var i = 0; i < 4; i++) {
          c.drawLine(
            Offset(10, 150.0 + i * 15),
            Offset(120, 150.0 + i * 15),
            stroke(const Color(0xFF5A2A6B), 2.5)..strokeCap = StrokeCap.round,
          );
        }
        c.save();
        c.translate(334, 92);
        c.rotate(s / 6 * 2 * pi);
        for (var i = 0; i < 4; i++) {
          c.drawLine(Offset.zero, const Offset(0, -20), stroke(const Color(0xFF5C574D), 2));
          c.drawRect(const Rect.fromLTWH(0, -20, 5, 12), fill(0xFFFCFBF7));
          c.rotate(pi / 2);
        }
        c.restore();
      case 'es':
        c.drawRect(const Rect.fromLTWH(0, 0, 390, 340), fill(0xFFF3E7CC));
        c.save();
        c.translate(64, 58);
        c.rotate(s / 24 * 2 * pi);
        c.drawCircle(Offset.zero, 20, fill(0xFFD9B861));
        for (var i = 0; i < 8; i++) {
          c.drawLine(const Offset(0, -32), const Offset(0, -42), stroke(const Color(0xFF9A7B2C), 2.4));
          c.rotate(pi / 4);
        }
        c.restore();
        c.drawPath(_hill(120, 104, 128, 110), fill(0xFFEADCB8));
        for (final (x, y) in const [(330.0, 150.0), (352.0, 164.0), (30.0, 200.0), (350.0, 300.0)]) {
          c.drawCircle(Offset(x, y), 9, fill(0xFF6E7F4E));
        }
        final a = .25 + (osc(3) + 1) / 2 * .35;
        for (final (x, y) in const [(150.0, 150.0), (220.0, 230.0), (40.0, 250.0)]) {
          final p = Path()
            ..moveTo(x, y)
            ..relativeQuadraticBezierTo(8, -4, 16, 0)
            ..relativeQuadraticBezierTo(8, 4, 16, 0);
          c.drawPath(p, stroke(const Color(0xFFC9A27E).withValues(alpha: a), 1.5));
        }
      case 'pt':
        c.drawRect(const Rect.fromLTWH(0, 0, 390, 340), fill(0xFFD2DEDB));
        final landP = Path()
          ..moveTo(0, 100)
          ..cubicTo(80, 90, 200, 110, 300, 96)
          ..cubicTo(320, 160, 290, 240, 330, 340)
          ..lineTo(0, 340)
          ..close();
        c.drawPath(landP, fill(0xFFE7E3D6));
        c.drawPath(landP, stroke(const Color(0xFF5C574D), 1.4));
        for (final (x, y, p) in const [
          (330.0, 140.0, 0.0),
          (340.0, 200.0, .4),
          (320.0, 290.0, .7),
          (20.0, 60.0, .2),
          (120.0, 40.0, .5),
        ]) {
          final w = Path()
            ..moveTo(x + osc(5, p) * 6, y)
            ..relativeQuadraticBezierTo(8, -5, 16, 0)
            ..relativeQuadraticBezierTo(8, 5, 16, 0);
          c.drawPath(w, stroke(const Color(0xFF8FA6A3), 1.6));
        }
        final beam = (osc(4) + 1) / 2;
        c.drawPath(
          Path()
            ..moveTo(352, 52)
            ..lineTo(390, 40)
            ..lineTo(390, 64)
            ..close(),
          fill(0xFFF4E3A6)..color = const Color(0xFFF4E3A6).withValues(alpha: .2 + beam * .7),
        );
        c.drawPath(
          Path()
            ..moveTo(344, 80)
            ..lineTo(347, 52)
            ..lineTo(357, 52)
            ..lineTo(360, 80)
            ..close(),
          fill(0xFFFCFBF7),
        );
        c.drawLine(
          const Offset(346, 70),
          const Offset(358, 70),
          stroke(const Color(0xFF8E1B16), 3)..strokeCap = StrokeCap.butt,
        );
        c.save();
        c.translate(357, 252 + osc(3.2) * 2);
        c.rotate(osc(3.2, .25) * .07);
        c.drawPath(
          Path()
            ..moveTo(-17, 0)
            ..lineTo(17, 0)
            ..lineTo(11, 8)
            ..lineTo(-11, 8)
            ..close(),
          fill(0xFF6B4F3A),
        );
        c.drawLine(Offset.zero, const Offset(0, -26), stroke(const Color(0xFF1C1B19), 1.3));
        c.drawPath(
          Path()
            ..moveTo(1, -24)
            ..lineTo(13, -4)
            ..lineTo(1, -4)
            ..close(),
          fill(0xFFFCFBF7),
        );
        c.restore();
      default:
        c.drawRect(const Rect.fromLTWH(0, 0, 390, 340), fill(0xFFE4E8EE));
        c.drawPath(_hill(120, 92, 112, 98), fill(0xFFD6D3C3));
        c.drawPath(_hill(190, 168, 200, 168), fill(0xFFE9E6DA));
        for (final (x, y, r) in const [
          (40.0, 112.0, 8.0),
          (56.0, 118.0, 6.0),
          (330.0, 98.0, 8.0),
          (348.0, 104.0, 6.0),
          (30.0, 236.0, 9.0),
          (360.0, 260.0, 9.0),
        ]) {
          c.drawCircle(Offset(x, y), r, fill(0xFF7C8A63));
        }
        for (final (x, y) in const [(300.0, 200.0), (40.0, 290.0)]) {
          c.drawRect(Rect.fromLTWH(x, y, 16, 12), fill(0xFFFCFBF7));
          c.drawPath(
            Path()
              ..moveTo(x - 2, y)
              ..lineTo(x + 8, y - 8)
              ..lineTo(x + 18, y)
              ..close(),
            fill(0xFF8E1B16),
          );
        }
    }
    // a cloud drifting over every country
    final x = -80 + ((s / 30) % 1) * 560;
    _CloudPainter._cloud(c, Offset(x, 150), 22, fill(0xD9FCFBF7));
  }

  Path _hill(double y0, double y1, double y2, double y3) => Path()
    ..moveTo(0, y0)
    ..cubicTo(80, y1, 160, y2, 220, y2 - 14)
    ..cubicTo(290, y3 - 14, 340, y3, 390, y3 - 6)
    ..lineTo(390, 340)
    ..lineTo(0, 340)
    ..close();

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.s != s || old.drawn != drawn || old.rank != rank || old.share != share || old.code != code;
}

// ---------------------------------------------------------------------------- the ladder of titles

class LadderPage extends StatelessWidget {
  const LadderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final app = App.I;
    final rank = app.engine.rank;
    final english = app.realm == 'en';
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
                    'Tangga gelar',
                    'The ladder of titles',
                    'La escala de títulos',
                    'L’échelle des titres',
                    'Die Titelleiter',
                    'A escada de títulos',
                  ),
                  style: T.display(26, pal.ink),
                ),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
              children: [
                Text(
                  tr(
                    'Tiap gelar berarti kosakata setara satu tingkat CEFR. Skor ujian juga ditentukan membaca, menyimak, menulis dan berbicara.',
                    'Each title means vocabulary at one CEFR level. A test score also depends on reading, listening, writing and speaking.',
                    'Cada título equivale al vocabulario de un nivel MCER. La nota de un examen también depende de leer, escuchar, escribir y hablar.',
                    'Chaque titre équivaut au vocabulaire d’un niveau CECRL. Un score dépend aussi de la lecture, de l’écoute, de l’écrit et de l’oral.',
                    'Jeder Titel steht für Wortschatz auf einer GER-Stufe. Ein Prüfungsergebnis hängt auch von Lesen, Hören, Schreiben und Sprechen ab.',
                    'Cada título significa vocabulário num nível do QECR. A nota de uma prova também depende de leitura, escuta, escrita e fala.',
                  ),
                  style: T.body(15.5, pal.muted, height: 1.45),
                ),
                const SizedBox(height: 12),
                for (var r = Engine.maxRank; r >= 0; r--)
                  Rise(delay: Dur.step * (Engine.maxRank - r), child: _LadderRung(r, rank, english ? app.banner : '')),
                const SizedBox(height: 12),
                if (english)
                  Text(
                    tr(
                      'TOEFL pada skala 1–6. Sumber: penyelarasan CEFR dari IELTS dan ETS. Tingkat kata dari Oxford 3000/5000.',
                      'TOEFL on the 1–6 scale. Sources: the CEFR alignments of IELTS and ETS. Word levels from the Oxford 3000/5000.',
                      'TOEFL en la escala de 1 a 6. Fuentes: las equivalencias MCER de IELTS y ETS. Niveles de palabras del Oxford 3000/5000.',
                      'TOEFL sur l’échelle de 1 à 6. Sources : les correspondances CECRL d’IELTS et d’ETS. Niveaux des mots selon l’Oxford 3000/5000.',
                      'TOEFL auf der Skala 1–6. Quellen: die GER-Zuordnungen von IELTS und ETS. Wortstufen aus den Oxford 3000/5000.',
                      'TOEFL na escala 1–6. Fontes: os alinhamentos ao QECR do IELTS e da ETS. Níveis das palavras do Oxford 3000/5000.',
                    ),
                    style: T.body(13.5, pal.muted, height: 1.4),
                  ),
                Press(
                  onTap: () => Navigator.of(context).push(paperRoute<void>(context, const SourcesPage())),
                  child: Container(
                    height: 48,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      tr(
                        'Dari mana angka ini?',
                        'Where do these numbers come from?',
                        '¿De dónde salen estos números?',
                        'D’où viennent ces chiffres ?',
                        'Woher kommen diese Zahlen?',
                        'De onde vêm esses números?',
                      ),
                      style: T.body(16, pal.ink, w: FontWeight.w500).copyWith(decoration: TextDecoration.underline),
                    ),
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

class _LadderRung extends StatelessWidget {
  final int r, rank;
  final String banner;
  const _LadderRung(this.r, this.rank, this.banner);

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final info = Engine.ranks[r];
    final held = r <= rank, here = r == rank;
    final state = here
        ? '${tr('Gelarmu', 'Your title', 'Tu título', 'Ton titre', 'Dein Titel', 'Seu título')}${r < Engine.maxRank ? ' · ${stageName(App.I.engine.stage)}' : ''}'
        : (held
              ? tr('Sudah dilalui', 'Passed', 'Superado', 'Franchi', 'Bestanden', 'Superado')
              : (r == rank + 1 ? tr('Berikutnya', 'Next', 'Siguiente', 'Suivant', 'Als Nächstes', 'Próximo') : ''));
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: pal.field,
        border: Border.all(color: here ? pal.tincture(r) : pal.line, width: here ? 2 : 1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Shield(r, width: 30, hollow: !held),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rankNames[r], style: T.display(19, held ? pal.ink : pal.muted)),
                Text('CEFR ${info.cefr}${state.isEmpty ? '' : ' · $state'}', style: T.body(12.5, pal.muted)),
              ],
            ),
          ),
          if (banner.isNotEmpty) ...[
            _Score('IELTS', info.ielts),
            const SizedBox(width: 10),
            _Score('TOEFL', info.toefl),
          ],
        ],
      ),
    );
  }
}

class _Score extends StatelessWidget {
  final String name, value;
  const _Score(this.name, this.value);

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    return SizedBox(
      width: 58,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(name, style: T.body(11, pal.muted)),
          Text(value.replaceAll('<', '< '), style: T.body(14, pal.ink)),
        ],
      ),
    );
  }
}
