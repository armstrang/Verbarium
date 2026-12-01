/// Settings → Home-screen widget: the look of the practice widget, paper or one of the glasses (WidgetGlass), and how
/// dense the glass is. Each look is shown as the widget would sit on three wallpapers drawn here: a bright one, a dark
/// one and a busy one, each at the density the widget would use there: the one chosen, lifted where that wallpaper
/// needs more for the words to read (WidgetGlass.shown).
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
    'Membaca wallpaper: kaca susu atau kaca asap, mana yang bisa paling bening di sana.',
    'Reads your wallpaper: frosted or smoked, whichever can stay clearest there.',
    'Lee tu fondo: esmerilado o ahumado, el que pueda quedar más claro ahí.',
    'Lit ton fond d’écran : dépoli ou fumé, celui qui peut rester le plus clair.',
    'Liest deinen Hintergrund: Milch- oder Rauchglas, je nachdem, was dort klarer bleiben kann.',
    'Lê seu papel de parede: fosco ou fumê, o que puder ficar mais claro ali.',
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
        const min = WidgetGlass.least;
        final floor = WidgetGlass.minFor(g, tinct);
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
                        'Widget tidak bisa memburamkan wallpaper di belakangnya. Jadi tiap huruf diberi bayangan halus, dan widget membaca warna wallpapermu: di wallpaper gelap kacanya bening, di wallpaper terang kacanya menebal sendiri secukupnya agar tulisan tetap terbaca.',
                        'A widget cannot blur the wallpaper behind it. So every letter has a soft shadow, and the widget reads your wallpaper’s colours: on a dark one the glass stays clear, on a light one it thickens just enough for the words to read.',
                        'Un widget no puede desenfocar el fondo que tiene detrás. Por eso cada letra lleva una sombra suave y el widget lee los colores de tu fondo: sobre uno oscuro el vidrio queda claro, sobre uno claro se espesa lo justo para que se lea.',
                        'Un widget ne peut pas flouter le fond d’écran derrière lui. Chaque lettre a donc une ombre douce, et le widget lit les couleurs de ton fond : sur un fond sombre, le verre reste clair ; sur un fond clair, il s’épaissit juste assez pour qu’on lise.',
                        'Ein Widget kann den Hintergrund nicht verwischen. Darum hat jeder Buchstabe einen weichen Schatten, und das Widget liest die Farben deines Hintergrunds: Auf dunklem bleibt das Glas klar, auf hellem wird es gerade so dicht, dass die Schrift lesbar bleibt.',
                        'Um widget não consegue desfocar o papel de parede atrás dele. Por isso cada letra tem uma sombra suave, e o widget lê as cores do seu fundo: num fundo escuro o vidro fica claro, num claro ele engrossa só o bastante para a leitura.',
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
                        d < floor
                            ? tr(
                                '$d % · di wallpaper terang kaca menebal sendiri sampai $floor % agar tetap terbaca',
                                '$d % · on a light wallpaper the glass thickens by itself, up to $floor %, to stay readable',
                                '$d % · sobre un fondo claro el vidrio se espesa solo, hasta $floor %, para leerse',
                                '$d % · sur un fond clair, le verre s’épaissit seul jusqu’à $floor % pour rester lisible',
                                '$d % · auf hellem Hintergrund wird das Glas von selbst dichter, bis $floor %, damit es lesbar bleibt',
                                '$d % · num fundo claro o vidro engrossa sozinho, até $floor %, para continuar legível',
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

  /// the main colours Android would report for this wallpaper
  List<Color> get colours => switch (this) {
    _Wall.bright => const [Color(0xFFFFF6DE), Color(0xFFBFE3F7), Color(0xFFF4DDB2)],
    _Wall.dark => const [Color(0xFF07080C), Color(0xFF2B3550), Color(0xFF15192A)],
    _Wall.busy => const [Color(0xFF1B4965), Color(0xFFF2C14E), Color(0xFFFFFFFF)],
  };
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
        ? WidgetGlass.adapt(density, wall.colours, lightHint: wall.light)
        : WidgetGlass.look(glass, tinct);
    final a = l == null ? 100 : WidgetGlass.shown(l, density, wall.colours);
    final ground = l == null ? Pal.day.field : l.base.withValues(alpha: a / 100);
    final ink = l?.ink ?? Pal.day.ink;
    final muted = l?.muted ?? Pal.day.muted;
    final light = l?.light ?? true;
    final edge = light ? const Color(0xFF1C1B19).withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.22);
    // the halo every word on glass carries in the widget (practice_widget_dark.xml, _light.xml)
    final halo = l == null
        ? null
        : [Shadow(color: (light ? Colors.white : Colors.black).withValues(alpha: 0.55), blurRadius: 1)];
    TextStyle h(TextStyle s) => halo == null ? s : s.copyWith(shadows: halo);
    final glassy = l != null;
    final radius = BorderRadius.circular(glassy ? 15 : 10);
    return CustomPaint(
      // the rim that catches the light at the upper left (w_glass_rim.9.png in the widget)
      foregroundPainter: glassy ? _RimPainter(radius) : null,
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: glassy ? null : ground,
          // the sheen inside the glass: white at the top, black at the foot (WidgetGlass.sheen)
          gradient: glassy
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.42, 1],
                  colors: [
                    Color.alphaBlend(Colors.white.withValues(alpha: WidgetGlass.sheen), ground),
                    ground,
                    Color.alphaBlend(Colors.black.withValues(alpha: WidgetGlass.sheen), ground),
                  ],
                )
              : null,
          border: Border.all(color: l == null ? Pal.day.line : edge),
          borderRadius: radius,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Aldmere', style: h(T.body(9.5, ink, w: FontWeight.w700))),
            const Spacer(),
            Text('The bridge was ___.', style: h(T.display(12, ink)), maxLines: 2),
            Text('adj.', style: h(T.body(9, muted))),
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
                        color: glassy ? Colors.white.withValues(alpha: WidgetGlass.fill(l) / 100) : null,
                        border: Border.all(color: light ? ink.withValues(alpha: 0.35) : ink.withValues(alpha: 0.55)),
                        borderRadius: BorderRadius.circular(glassy ? 9 : 5),
                      ),
                      child: Text(w, style: h(T.body(9, ink, w: FontWeight.w700)), maxLines: 1),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// the rim of the glass in small: a line brightest at the upper left, fading round to the lower right
class _RimPainter extends CustomPainter {
  final BorderRadius radius;
  const _RimPainter(this.radius);

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawRRect(
      radius.toRRect(r).deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white.withValues(alpha: 0.85), Colors.white.withValues(alpha: 0.14)],
        ).createShader(r),
    );
  }

  @override
  bool shouldRepaint(_RimPainter o) => o.radius != radius;
}
