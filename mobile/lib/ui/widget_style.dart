/// Settings → Home-screen widget: the look of the practice widget, paper or one of the glasses (WidgetGlass), and how
/// dense the glass is. Each look is shown as the widget would sit on three wallpapers drawn here: a bright one, a dark
/// one and a busy one. A glass cannot be made thinner than the density at which its words still read.
library;

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/lang.dart';
import '../app/widget_glass.dart';
import 'theme.dart';
import 'widgets.dart';

String glassName(Glass g) => switch (g) {
  Glass.paper => tr('Kertas', 'Paper', 'Papel', 'Papier', 'Papier', 'Papel'),
  Glass.smoke => tr('Kaca Asap', 'Smoked Glass', 'Vidrio ahumado', 'Verre fumé', 'Rauchglas', 'Vidro fumê'),
  Glass.milk => tr('Kaca Susu', 'Frosted Glass', 'Vidrio esmerilado', 'Verre dépoli', 'Milchglas', 'Vidro fosco'),
  Glass.candle => tr(
    'Kaca Lilin',
    'Candle Glass',
    'Vidrio de vela',
    'Verre à la bougie',
    'Kerzenglas',
    'Vidro de vela',
  ),
  Glass.tincture => tr(
    'Kaca Lambang',
    'Heraldic Glass',
    'Vidrio heráldico',
    'Verre héraldique',
    'Wappenglas',
    'Vidro heráldico',
  ),
  Glass.auto => tr(
    'Kaca Adaptif',
    'Adaptive Glass',
    'Vidrio adaptable',
    'Verre adaptatif',
    'Anpassungsglas',
    'Vidro adaptável',
  ),
};

String _glassAbout(Glass g) => switch (g) {
  Glass.paper => tr(
    'Kertas pekat, seperti biasa.',
    'Solid paper, as before.',
    'Papel opaco, como antes.',
    'Papier opaque, comme avant.',
    'Festes Papier, wie bisher.',
    'Papel opaco, como antes.',
  ),
  Glass.smoke => tr(
    'Kaca gelap, tulisan terang. Cocok di wallpaper apa pun.',
    'Dark glass, light words. At home on any wallpaper.',
    'Vidrio oscuro, letras claras. Va bien con cualquier fondo.',
    'Verre sombre, mots clairs. Va avec tous les fonds d’écran.',
    'Dunkles Glas, helle Schrift. Passt zu jedem Hintergrund.',
    'Vidro escuro, letras claras. Combina com qualquer papel de parede.',
  ),
  Glass.milk => tr(
    'Kaca terang seperti susu, tulisan gelap.',
    'Milky light glass, dark words.',
    'Vidrio claro como la leche, letras oscuras.',
    'Verre laiteux et clair, mots sombres.',
    'Helles Milchglas, dunkle Schrift.',
    'Vidro claro e leitoso, letras escuras.',
  ),
  Glass.candle => tr(
    'Kaca hangat untuk malam, tidak menyilaukan.',
    'Warm glass for the night, easy on the eyes.',
    'Vidrio cálido para la noche, no deslumbra.',
    'Verre chaud pour la nuit, doux pour les yeux.',
    'Warmes Glas für die Nacht, blendet nicht.',
    'Vidro quente para a noite, não ofusca.',
  ),
  Glass.tincture => tr(
    'Kaca berwarna gelarmu; berganti saat kamu naik gelar.',
    'Glass in the colour of your title; it changes when you rise.',
    'Vidrio del color de tu título; cambia cuando asciendes.',
    'Verre aux couleurs de ton titre ; il change quand tu montes.',
    'Glas in der Farbe deines Titels; es wechselt, wenn du aufsteigst.',
    'Vidro na cor do seu título; muda quando você sobe.',
  ),
  Glass.auto => tr(
    'Membaca wallpaper: kaca susu di wallpaper terang, kaca asap di yang gelap.',
    'Reads your wallpaper: frosted on a light one, smoked on a dark one.',
    'Lee tu fondo: esmerilado si es claro, ahumado si es oscuro.',
    'Lit ton fond d’écran : dépoli s’il est clair, fumé s’il est sombre.',
    'Liest deinen Hintergrund: Milchglas auf hellem, Rauchglas auf dunklem.',
    'Lê seu papel de parede: fosco se for claro, fumê se for escuro.',
  ),
};

class WidgetStylePage extends StatelessWidget {
  const WidgetStylePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) {
        final pal = Look.of(context).pal;
        final app = App.I;
        final g = app.glass;
        final tinct = app.glassTincture;
        final min = WidgetGlass.minFor(g, tinct);
        final d = app.glassDensity;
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
                        'Widget layar utama',
                        'Home-screen widget',
                        'Widget de inicio',
                        'Widget d’accueil',
                        'Startbildschirm-Widget',
                        'Widget da tela inicial',
                      ),
                      style: T.display(25, pal.ink),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 28),
                  children: [
                    Text(
                      tr(
                        'Widget tidak bisa memburamkan wallpaper di belakangnya, jadi kaca di sini dibuat cukup pekat agar tulisannya selalu terbaca, di wallpaper seterang atau segelap apa pun.',
                        'A widget cannot blur the wallpaper behind it, so these glasses are just dense enough for their words to read on any wallpaper, however light or dark.',
                        'Un widget no puede desenfocar el fondo que tiene detrás, así que estos vidrios son lo bastante densos para leerse sobre cualquier fondo, claro u oscuro.',
                        'Un widget ne peut pas flouter le fond d’écran derrière lui : ces verres sont donc juste assez denses pour se lire sur n’importe quel fond, clair ou sombre.',
                        'Ein Widget kann den Hintergrund nicht verwischen. Diese Gläser sind darum gerade dicht genug, um auf jedem Hintergrund lesbar zu bleiben, ob hell oder dunkel.',
                        'Um widget não consegue desfocar o papel de parede atrás dele, então estes vidros são densos o bastante para serem lidos em qualquer fundo, claro ou escuro.',
                      ),
                      style: T.body(15.5, pal.muted, height: 1.45),
                    ),
                    const SizedBox(height: 14),
                    for (final s in Glass.values) ...[
                      _StyleCard(
                        glass: s,
                        chosen: s == g,
                        density: s == g ? d : WidgetGlass.startFor(s, tinct),
                        tinct: tinct,
                        onTap: () => app.put('wg', s.name),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (g != Glass.paper) ...[
                      const SizedBox(height: 6),
                      Label(
                        tr(
                          'Kepekatan kaca',
                          'Glass density',
                          'Densidad del vidrio',
                          'Densité du verre',
                          'Glasdichte',
                          'Densidade do vidro',
                        ),
                      ),
                      SliderTheme(
                        data: SliderThemeData(
                          activeTrackColor: pal.ink,
                          inactiveTrackColor: pal.line,
                          thumbColor: pal.ink,
                          overlayColor: pal.ink.withValues(alpha: 0.1),
                          trackHeight: 3,
                        ),
                        child: Slider(
                          value: d.toDouble(),
                          min: min.toDouble(),
                          max: WidgetGlass.maxDensity.toDouble(),
                          divisions: WidgetGlass.maxDensity - min,
                          semanticFormatterCallback: (v) =>
                              '${tr('Kepekatan kaca', 'Glass density', 'Densidad del vidrio', 'Densité du verre', 'Glasdichte', 'Densidade do vidro')}, ${v.round()} %',
                          onChanged: (v) => app.put('wo', v.round()),
                        ),
                      ),
                      Text(
                        d <= min
                            ? tr(
                                '$d % · batas terbaca: lebih bening lagi, tulisannya bisa hilang di wallpaper terang',
                                '$d % · the edge of reading: any clearer and the words could vanish on a light wallpaper',
                                '$d % · límite de lectura: más claro y las letras podrían perderse en un fondo claro',
                                '$d % · limite de lecture : plus clair, les mots pourraient disparaître sur un fond clair',
                                '$d % · Grenze der Lesbarkeit: noch klarer, und die Schrift könnte auf hellem Grund verschwinden',
                                '$d % · limite de leitura: mais claro e as letras poderiam sumir num fundo claro',
                              )
                            : '$d %',
                        style: T.body(14.5, pal.muted),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StyleCard extends StatelessWidget {
  final Glass glass;
  final bool chosen;
  final int density;
  final Color tinct;
  final VoidCallback onTap;
  const _StyleCard({
    required this.glass,
    required this.chosen,
    required this.density,
    required this.tinct,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    return Semantics(
      selected: chosen,
      button: true,
      child: Press(
        onTap: onTap,
        label: glassName(glass),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(
            color: pal.field,
            border: Border.all(color: chosen ? pal.ink : pal.line, width: chosen ? 2.5 : 1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(glassName(glass), style: T.display(20, pal.ink))),
                  if (chosen) Icon(Icons.check, color: pal.ink, size: 22, semanticLabel: null),
                ],
              ),
              Text(_glassAbout(glass), style: T.body(14.5, pal.muted, height: 1.35)),
              const SizedBox(height: 10),
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (final w in _Wall.values) ...[
                      if (w != _Wall.values.first) const SizedBox(width: 6),
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 0.86,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CustomPaint(
                              painter: _WallPainter(w),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: _MiniWidget(glass: glass, wall: w, density: density, tinct: tinct),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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

/// three wallpapers to judge a glass by: a bright beach, a night, and a busy pattern
enum _Wall { bright, dark, busy }

extension on _Wall {
  bool get light => this == _Wall.bright;
}

class _WallPainter extends CustomPainter {
  final _Wall w;
  const _WallPainter(this.w);

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    switch (w) {
      case _Wall.bright:
        c.drawRect(
          r,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFBFE3F7), Color(0xFFFFF6DE), Color(0xFFF4DDB2)],
            ).createShader(r),
        );
      case _Wall.dark:
        c.drawRect(
          r,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(0.6, -0.6),
              radius: 1.2,
              colors: [Color(0xFF2B3550), Color(0xFF07080C)],
            ).createShader(r),
        );
      case _Wall.busy:
        const stripes = [Color(0xFFF2C14E), Color(0xFF1B4965), Color(0xFFFFFFFF), Color(0xFF9B2226)];
        final band = s.width / 6;
        c.save();
        c.translate(s.width / 2, s.height / 2);
        c.rotate(-0.5);
        for (var i = -8; i < 8; i++) {
          c.drawRect(
            Rect.fromLTWH(i * band, -s.height, band, s.height * 2),
            Paint()..color = stripes[(i % stripes.length + stripes.length) % stripes.length],
          );
        }
        c.restore();
    }
  }

  @override
  bool shouldRepaint(_WallPainter o) => o.w != w;
}

/// the widget in small: its glass over the wallpaper, a line of words and two options
class _MiniWidget extends StatelessWidget {
  final Glass glass;
  final _Wall wall;
  final int density;
  final Color tinct;
  const _MiniWidget({required this.glass, required this.wall, required this.density, required this.tinct});

  @override
  Widget build(BuildContext context) {
    final l = glass == Glass.auto
        ? (wall.light ? WidgetGlass.milk : WidgetGlass.smoke)
        : WidgetGlass.look(glass, tinct);
    final ground = l == null ? Pal.day.field : l.base.withValues(alpha: density / 100);
    final ink = l?.ink ?? Pal.day.ink;
    final muted = l?.muted ?? Pal.day.muted;
    final light = l?.light ?? true;
    final edge = light ? const Color(0xFF1C1B19).withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.22);
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: ground,
        border: Border.all(color: l == null ? Pal.day.line : edge),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Aldmere', style: T.body(9.5, ink, w: FontWeight.w700)),
          const Spacer(),
          Text('The bridge was ___.', style: T.display(12, ink), maxLines: 2),
          Text('adj.', style: T.body(9, muted)),
          const Spacer(),
          Row(
            children: [
              for (final (i, w) in const ['ancient', 'sudden'].indexed) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 18,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: light && l != null ? Colors.white.withValues(alpha: 0.4) : null,
                      border: Border.all(color: light ? ink.withValues(alpha: 0.35) : ink.withValues(alpha: 0.55)),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(w, style: T.body(9, ink, w: FontWeight.w700), maxLines: 1),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
