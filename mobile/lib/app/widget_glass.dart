import 'dart:math';
import 'dart:ui' show Color;

/// The looks of the home-screen widget (PracticeWidget.kt). A widget cannot blur the wallpaper behind it, so glass
/// is a tinted layer just dense enough that its words stay readable. Two things let it be clear:
///  * every word on glass carries a halo, a soft shadow in the glass's own tone (black under light words, white under
///    dark ones; the layouts `practice_widget_dark.xml` and `_light.xml`), counted here as a veil of [halo] laid
///    over the ground right beside a letter;
///  * the widget reads the wallpaper's three main colours (Android 8.1+) and makes the glass only as dense as those
///    need ([need]), each pushed a little towards the worst case ([margin]) since a wallpaper is more than three
///    colours. Without them it falls back to [GlassLook.min], the density that reads on pure white and pure black.
/// The density chosen in Settings (`set.wo`) goes down to [least]; the widget lifts it where the wallpaper asks.
/// Everything is composited in sRGB, as launchers do, and judged by WCAG's 4.5:1. The app sends the widget these
/// numbers in deck.json (`glass`); Glass.kt repeats [need] with them, step for step.
enum Glass { paper, smoke, milk, candle, tincture, auto }

class GlassLook {
  /// the tint of the glass
  final Color base;

  /// light glass carries dark words
  final bool light;

  /// the words and the smaller words
  final Color ink, muted;

  /// the density (%) that reads on any wallpaper, pure white or pure black, and the one a learner starts with
  final int min, start;

  const GlassLook(this.base, this.light, this.ink, this.muted, this.min, this.start);
}

class WidgetGlass {
  static const maxDensity = 95;

  /// the clearest a glass may be chosen; below this it no longer looks like glass but like words on the wallpaper
  static const least = 30;

  /// the halo's veil beside a letter: Android's 1 dp shadow at 55 % leaves about this much at a stroke's edge; thin,
  /// so the words seem part of the glass rather than laid on it
  static const halo = 0.20;

  /// the sheen inside the glass (w_glass_sheen.xml): white at the top, black at the foot, each this strong; counted
  /// as a veil of the colour that works against the words (white behind light words, black behind dark ones)
  static const sheen = 0.10;

  /// how far each of the wallpaper's main colours is pushed towards the worst case before it is trusted
  static const margin = 0.25;

  static const smoke = GlassLook(Color(0xFF14120E), false, Color(0xFFFFFFFF), Color(0xFFECE6D8), 66, 40);
  static const milk = GlassLook(Color(0xFFF5F2EA), true, Color(0xFF1C1B19), Color(0xFF36322B), 59, 40);
  static const candle = GlassLook(Color(0xFF1E1A14), false, Color(0xFFF6ECD2), Color(0xFFEADFC4), 71, 40);

  /// the white of an option's fill (%), counted in [contrast]: a thin capsule of glass on dark glass, a milkier one
  /// on light glass
  static const optionFill = 40, optionFillDark = 10;

  static int fill(GlassLook l) => l.light ? optionFill : optionFillDark;

  /// heraldic glass: the tincture of the title held, darkened towards ink so white words keep their contrast
  static GlassLook tincture(Color t) =>
      GlassLook(mix(t, const Color(0xFF000000), 0.45), false, const Color(0xFFFFFFFF), const Color(0xFFF4EFE4), 71, 40);

  static Glass parse(Object? v) => Glass.values.firstWhere((g) => g.name == v, orElse: () => Glass.paper);

  /// the look of a concrete style ([Glass.auto] is decided by the widget from the wallpaper: milk or smoke)
  static GlassLook? look(Glass g, Color tinct) => switch (g) {
    Glass.smoke => smoke,
    Glass.milk => milk,
    Glass.candle => candle,
    Glass.tincture => tincture(tinct),
    Glass.paper || Glass.auto => null,
  };

  /// the lowest density a style allows (auto: the stricter of milk and smoke)
  static int minFor(Glass g, Color tinct) =>
      g == Glass.auto ? (milk.min > smoke.min ? milk.min : smoke.min) : (look(g, tinct)?.min ?? 100);

  static int startFor(Glass g, Color tinct) =>
      g == Glass.auto ? (milk.start > smoke.start ? milk.start : smoke.start) : (look(g, tinct)?.start ?? 100);

  /// the density chosen: what was set, between [least] and [maxDensity] (the widget lifts it where the wallpaper asks)
  static int density(Glass g, Color tinct, Object? chosen) {
    if (g == Glass.paper) return 100;
    final c = (chosen as num?)?.toInt() ?? startFor(g, tinct);
    return c.clamp(least, maxDensity);
  }

  /// the walls a wallpaper's main colours stand for: each as it is, and pushed by [margin] towards the colour that
  /// is hardest for this glass (white behind dark glass, black behind light glass)
  static List<Color> guard(GlassLook l, List<Color> walls) => [
    for (final w in walls) ...[w, mix(w, l.light ? const Color(0xFF000000) : const Color(0xFFFFFFFF), margin)],
  ];

  /// the density this look needs over a wallpaper with these main colours (none known: [GlassLook.min])
  static int need(GlassLook l, List<Color>? walls) {
    if (walls == null || walls.isEmpty) return l.min;
    final g = guard(l, walls);
    for (var a = least; a < maxDensity; a++) {
      if (g.every((w) => contrastOn(l, a, w) >= 4.5)) return a;
    }
    return maxDensity;
  }

  /// what the widget shows: the density chosen, lifted to what the wallpaper needs
  static int shown(GlassLook l, int chosen, List<Color>? walls) => max(chosen, need(l, walls));

  /// Adaptive Glass over a wallpaper: of frosted and smoked, the one that can stay clearer (a tie: by the wallpaper's
  /// own lightness, as Android hints)
  static GlassLook adapt(int chosen, List<Color>? walls, {required bool lightHint}) {
    final m = shown(milk, chosen, walls), s = shown(smoke, chosen, walls);
    if (m != s) return m < s ? milk : smoke;
    return lightHint ? milk : smoke;
  }

  /// what deck.json carries for the widget
  static Map<String, Object> forWidget(Glass g, Color tinct, Object? chosen) {
    final a = density(g, tinct, chosen);
    Map<String, Object> one(GlassLook l) => {
      'base': hex(l.base),
      'light': l.light,
      'ink': hex(l.ink),
      'muted': hex(l.muted),
      'alpha': a,
      'floor': l.min,
      'fill': fill(l),
    };
    return {
      'style': g.name,
      'least': least,
      'top': maxDensity,
      'halo': halo,
      'margin': margin,
      'sheen': sheen,
      if (look(g, tinct) case final l?) 'look': one(l),
      if (g == Glass.auto) ...{'light': one(milk), 'dark': one(smoke)},
    };
  }

  static String hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  static Color mix(Color a, Color b, double t) =>
      Color.from(alpha: 1, red: a.r + (b.r - a.r) * t, green: a.g + (b.g - a.g) * t, blue: a.b + (b.b - a.b) * t);

  /// the glass at [percent] over [wall], as a launcher composites it
  static Color over(GlassLook l, int percent, Color wall) => mix(wall, l.base, percent / 100);

  static double _lin(double c) => c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4).toDouble();
  static double luminance(Color c) => 0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);
  static double ratio(Color a, Color b) {
    final la = luminance(a), lb = luminance(b);
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
  }

  /// the worst contrast of a look's words at [percent] over one wall: on the glass and on an option, each ground
  /// veiled by the halo beside the letter
  static double contrastOn(GlassLook l, int percent, Color wall) {
    final shade = l.light ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    final g = mix(over(l, percent, wall), l.light ? const Color(0xFF000000) : const Color(0xFFFFFFFF), sheen);
    final grounds = [g, mix(g, const Color(0xFFFFFFFF), fill(l) / 100)];
    var worst = double.infinity;
    for (final t in [l.ink, l.muted]) {
      for (final b in grounds) {
        worst = min(worst, ratio(t, mix(b, shade, halo)));
      }
    }
    return worst;
  }

  /// the worst contrast at [percent] over the two worst wallpapers, pure white and pure black
  static double contrast(GlassLook l, int percent) =>
      min(contrastOn(l, percent, const Color(0xFFFFFFFF)), contrastOn(l, percent, const Color(0xFF000000)));
}
