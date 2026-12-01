import 'dart:math';
import 'dart:ui' show Color;

/// The looks of the home-screen widget (PracticeWidget.kt). A widget cannot blur the wallpaper behind it, so glass
/// is a tinted layer just dense enough that its words stay readable on any wallpaper: every [GlassLook] has a
/// [GlassLook.min] density at which its ink and muted text keep 4.5:1 against the worst wallpaper, pure white and
/// pure black (composited in sRGB, as launchers do). The density chosen in Settings (`set.wo`) never goes below it.
/// The app sends the widget the resolved colours in deck.json (`glass`), so these numbers live only here.
enum Glass { paper, smoke, milk, candle, tincture, auto }

class GlassLook {
  /// the tint of the glass
  final Color base;

  /// light glass carries dark words
  final bool light;

  /// the words and the smaller words
  final Color ink, muted;

  /// the lowest density (%) that still reads, and the one a learner starts with
  final int min, start;

  const GlassLook(this.base, this.light, this.ink, this.muted, this.min, this.start);
}

class WidgetGlass {
  static const maxDensity = 95;

  static const smoke = GlassLook(Color(0xFF14120E), false, Color(0xFFFFFFFF), Color(0xFFECE6D8), 66, 74);
  static const milk = GlassLook(Color(0xFFF5F2EA), true, Color(0xFF1C1B19), Color(0xFF36322B), 66, 78);
  static const candle = GlassLook(Color(0xFF1E1A14), false, Color(0xFFF6ECD2), Color(0xFFEADFC4), 70, 78);

  /// the white of a light option's fill on milk glass (%), counted in [contrast]
  static const optionFill = 40;

  /// heraldic glass: the tincture of the title held, darkened towards ink so white words keep their contrast
  static GlassLook tincture(Color t) =>
      GlassLook(mix(t, const Color(0xFF000000), 0.45), false, const Color(0xFFFFFFFF), const Color(0xFFF4EFE4), 72, 80);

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

  /// the density used: what was chosen, never below what reads, never above [maxDensity]
  static int density(Glass g, Color tinct, Object? chosen) {
    if (g == Glass.paper) return 100;
    final c = (chosen as num?)?.toInt() ?? startFor(g, tinct);
    return c.clamp(minFor(g, tinct), maxDensity);
  }

  /// what deck.json carries for the widget
  static Map<String, Object> forWidget(Glass g, Color tinct, Object? chosen) {
    final a = density(g, tinct, chosen);
    Map<String, Object> one(GlassLook l) => {
      'base': hex(l.base),
      'light': l.light,
      'ink': hex(l.ink),
      'muted': hex(l.muted),
      'alpha': a < l.min ? l.min : a,
    };
    return {
      'style': g.name,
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

  /// the worst contrast of a look's words at [percent], over white and black, on the glass and on an option
  static double contrast(GlassLook l, int percent) {
    var worst = double.infinity;
    for (final wall in const [Color(0xFFFFFFFF), Color(0xFF000000)]) {
      final g = over(l, percent, wall);
      final grounds = [g, if (l.light) mix(g, const Color(0xFFFFFFFF), optionFill / 100)];
      for (final t in [l.ink, l.muted]) {
        for (final b in grounds) {
          worst = min(worst, ratio(t, b));
        }
      }
    }
    return worst;
  }
}
