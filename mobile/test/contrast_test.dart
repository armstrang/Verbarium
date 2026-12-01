import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/app/widget_glass.dart';
import 'package:verbarium/ui/theme.dart';

double _lin(double c) => c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4).toDouble();
double lum(Color c) => 0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);
double ratio(Color a, Color b) {
  final x = lum(a), y = lum(b);
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  for (final entry in {'kertas': Pal.day, 'lilin': Pal.night}.entries) {
    final p = entry.value;
    test('${entry.key}: every pair that carries text reaches 4.5:1', () {
      final pairs = <String, List<Color>>{
        'ink on paper': [p.ink, p.bg],
        'ink on deep': [p.ink, p.deep],
        'ink on field': [p.ink, p.field],
        'muted on paper': [p.muted, p.bg],
        'muted on deep': [p.muted, p.deep],
        'muted on field': [p.muted, p.field],
        'good on paper': [p.good, p.bg],
        'bad on paper': [p.bad, p.bg],
        'bad on field': [p.bad, p.field],
        'paper on ink (chosen option)': [p.bg, p.ink],
        for (var r = 0; r < p.tinctures.length; r++) 'button text on tincture $r': [p.onAccent, p.tincture(r)],
        for (var r = 0; r < p.tinctures.length; r++) 'tincture $r as text on paper': [p.tincture(r), p.bg],
      };
      final low = [
        for (final e in pairs.entries)
          if (ratio(e.value[0], e.value[1]) < 4.5) '${e.key}: ${ratio(e.value[0], e.value[1]).toStringAsFixed(2)}',
      ];
      expect(low, isEmpty);
    });

    test('${entry.key}: lines and tinctures stand out from the paper (3:1 for shapes)', () {
      final low = [
        for (var r = 0; r < p.tinctures.length; r++)
          if (ratio(p.tincture(r), p.bg) < 3) 'tincture $r',
      ];
      expect(low, isEmpty);
    });
  }

  test('widget glass: at its lowest density every look reads 4.5:1 on a white and on a black wallpaper', () {
    final looks = <String, GlassLook>{
      'smoke': WidgetGlass.smoke,
      'milk': WidgetGlass.milk,
      'candle': WidgetGlass.candle,
      for (var r = 0; r < Pal.day.tinctures.length; r++) 'tincture $r': WidgetGlass.tincture(Pal.day.tincture(r)),
    };
    for (final e in looks.entries) {
      final l = e.value;
      expect(WidgetGlass.contrast(l, l.min), greaterThanOrEqualTo(4.5), reason: '${e.key} at ${l.min}%');
      expect(WidgetGlass.contrast(l, l.start), greaterThanOrEqualTo(4.5), reason: '${e.key} at ${l.start}%');
      expect(l.start, greaterThanOrEqualTo(l.min));
    }
    // and the rule is the one this file checks the app with
    expect(
      WidgetGlass.ratio(const Color(0xFF1C1B19), const Color(0xFFF5F2EA)),
      closeTo(ratio(Pal.day.ink, Pal.day.bg), 0.05),
    );
  });

  test('widget glass: a density below what reads is lifted, above the top is held, paper is opaque', () {
    final t = Pal.day.tincture(1);
    expect(WidgetGlass.density(Glass.smoke, t, 10), WidgetGlass.smoke.min);
    expect(WidgetGlass.density(Glass.smoke, t, 200), WidgetGlass.maxDensity);
    expect(WidgetGlass.density(Glass.milk, t, null), WidgetGlass.milk.start);
    expect(WidgetGlass.density(Glass.paper, t, 40), 100);
    expect(WidgetGlass.density(Glass.auto, t, 50), greaterThanOrEqualTo(WidgetGlass.milk.min));
    expect(WidgetGlass.parse('nonsense'), Glass.paper);
    final w = WidgetGlass.forWidget(Glass.auto, t, 70);
    expect(w['style'], 'auto');
    expect((w['light'] as Map)['ink'], '#1C1B19');
    expect((w['dark'] as Map)['alpha'], greaterThanOrEqualTo(WidgetGlass.smoke.min));
  });
}
