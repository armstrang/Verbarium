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
        'ink on elevated': [p.ink, p.elevated],
        'muted on paper': [p.muted, p.bg],
        'muted on deep': [p.muted, p.deep],
        'muted on field': [p.muted, p.field],
        'muted on elevated': [p.muted, p.elevated],
        'goldInk on paper': [p.goldInk, p.bg],
        'goldInk on field': [p.goldInk, p.field],
        'goldInk on elevated': [p.goldInk, p.elevated],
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

    test('${entry.key}: lines, strong borders and tinctures stand out from the paper (3:1 for shapes)', () {
      final low = [
        for (var r = 0; r < p.tinctures.length; r++)
          if (ratio(p.tincture(r), p.bg) < 3) 'tincture $r',
        if (ratio(p.borderStrong, p.bg) < 3) 'borderStrong on bg',
        if (ratio(p.borderStrong, p.field) < 3) 'borderStrong on field',
        if (ratio(p.gold, p.bg) < 3) 'gold on bg',
      ];
      expect(low, isEmpty);
    });
  }

  final looks = <String, GlassLook>{
    'smoke': WidgetGlass.smoke,
    'milk': WidgetGlass.milk,
    'candle': WidgetGlass.candle,
    for (var r = 0; r < Pal.day.tinctures.length; r++) 'tincture $r': WidgetGlass.tincture(Pal.day.tincture(r)),
  };

  test('widget glass: with no wallpaper known, every look reads 4.5:1 on white and on black, and no clearer would', () {
    for (final e in looks.entries) {
      final l = e.value;
      expect(WidgetGlass.contrast(l, l.min), greaterThanOrEqualTo(4.5), reason: '${e.key} at ${l.min}%');
      // the floor is honest: a point clearer and some wallpaper would drop below (tight for the plain glasses)
      if (!e.key.startsWith('tincture')) {
        expect(WidgetGlass.contrast(l, l.min - 1), lessThan(4.5), reason: '${e.key} at ${l.min - 1}%');
      }
      expect(l.start, greaterThanOrEqualTo(WidgetGlass.least));
      expect(WidgetGlass.need(l, null), l.min);
    }
    // and the rule is the one this file checks the app with
    expect(WidgetGlass.ratio(Pal.day.ink, Pal.day.bg), closeTo(ratio(Pal.day.ink, Pal.day.bg), 0.05));
  });

  test('widget glass: over a known wallpaper the glass is as clear as its colours allow, and still reads', () {
    final rnd = Random(7);
    Color any() => Color.fromARGB(255, rnd.nextInt(256), rnd.nextInt(256), rnd.nextInt(256));
    for (var i = 0; i < 400; i++) {
      final walls = [any(), any(), any()];
      for (final e in looks.entries) {
        final l = e.value;
        final a = WidgetGlass.need(l, walls);
        expect(a, inInclusiveRange(WidgetGlass.least, l.min), reason: e.key);
        for (final w in WidgetGlass.guard(l, walls)) {
          expect(WidgetGlass.contrastOn(l, a, w), greaterThanOrEqualTo(4.5), reason: '${e.key} at $a% over $w');
        }
      }
    }
    // a night wallpaper lets smoked glass go down to the clearest; a white one keeps it at its floor
    const night = [Color(0xFF07080C), Color(0xFF2B3550), Color(0xFF15192A)];
    expect(WidgetGlass.need(WidgetGlass.smoke, night), WidgetGlass.least);
    expect(WidgetGlass.need(WidgetGlass.smoke, const [Color(0xFFFFFFFF)]), WidgetGlass.smoke.min);
    // and Adaptive Glass picks the one that can stay clearer
    expect(WidgetGlass.adapt(30, night, lightHint: true), WidgetGlass.smoke);
    const beach = [Color(0xFFFFF6DE), Color(0xFFBFE3F7), Color(0xFFF4DDB2)];
    expect(WidgetGlass.adapt(30, beach, lightHint: false), WidgetGlass.milk);
  });

  test('widget glass: the chosen density stays between the clearest and the top, paper is opaque', () {
    final t = Pal.day.tincture(1);
    expect(WidgetGlass.density(Glass.smoke, t, 10), WidgetGlass.least);
    expect(WidgetGlass.density(Glass.smoke, t, 200), WidgetGlass.maxDensity);
    expect(WidgetGlass.density(Glass.milk, t, null), WidgetGlass.milk.start);
    expect(WidgetGlass.density(Glass.paper, t, 40), 100);
    expect(WidgetGlass.shown(WidgetGlass.smoke, 30, null), WidgetGlass.smoke.min);
    expect(WidgetGlass.shown(WidgetGlass.smoke, 80, const [Color(0xFF000000)]), 80);
    expect(WidgetGlass.parse('nonsense'), Glass.paper);
    final w = WidgetGlass.forWidget(Glass.auto, t, 70);
    expect(w['style'], 'auto');
    expect(w['halo'], WidgetGlass.halo);
    expect((w['light'] as Map)['ink'], '#1C1B19');
    expect((w['dark'] as Map)['alpha'], 70);
    expect((w['dark'] as Map)['floor'], WidgetGlass.smoke.min);
  });
}
