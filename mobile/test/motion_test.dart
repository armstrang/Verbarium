// The app keeps one tempo: every timing of the screens is a token in Dur (lib/ui/theme.dart), so a change of pace is
// made in one place, and a movement made with Dur.of honours calm motion. A clock of the game (a trial's seconds) is
// not motion and says so on its line.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/engine/jobs.dart';
import 'package:verbarium/ui/fx.dart';
import 'package:verbarium/ui/pixel.dart';
import 'package:verbarium/ui/theme.dart';

void main() {
  test('no timing is written outside Dur', () {
    final literal = RegExp(r'Duration\((milliseconds|seconds|minutes|microseconds):');
    final found = <String>[];
    for (final f in Directory('lib/ui').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.endsWith('theme.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (literal.hasMatch(lines[i]) && !lines[i].contains('// a clock, not motion')) {
          found.add('${f.path}:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(found, isEmpty, reason: 'use a token from Dur instead:\n${found.join('\n')}');
  });

  test('leaving is quicker than arriving', () {
    expect(Dur.out < Dur.enter, isTrue);
    expect(Dur.tap < Dur.out, isTrue);
    expect(Dur.readQuick < Dur.read, isTrue);
  });

  test('calm motion makes a movement instant', () {
    expect(Dur.of(Dur.enter, true), Duration.zero);
    expect(Dur.of(Dur.enter, false), Dur.enter);
  });

  test('paper does not bounce', () {
    // the curves for pages and ink stay inside their range; only the seal may overshoot
    for (final c in [Ease.enter, Ease.out, Ease.ink]) {
      for (var t = 0.0; t <= 1.0; t += 0.05) {
        final v = c.transform(t);
        expect(v, inInclusiveRange(-0.0001, 1.0001), reason: '$c at $t');
      }
    }
    expect(Ease.seal, isA<Curve>());
  });

  Widget host(Widget child, {bool calm = false, Pal pal = Pal.day}) => MaterialApp(
    home: Look(pal: pal, rank: 2, calm: calm, child: Material(child: Center(child: child))),
  );

  testWidgets('a number counts up to its new value, and with calm motion is simply there', (tester) async {
    await tester.pumpWidget(host(const Odometer(120, from: 0, style: TextStyle(fontSize: 20))));
    await tester.pump(Dur.count ~/ 3);
    final mid = int.parse((tester.widget<Text>(find.byType(Text)).data)!);
    expect(mid, inExclusiveRange(0, 120));
    await tester.pump(Dur.count);
    expect(find.text('120'), findsOneWidget);

    await tester.pumpWidget(host(const Odometer(80, from: 0, style: TextStyle(fontSize: 20)), calm: true));
    await tester.pump();
    expect(find.text('80'), findsOneWidget);
    // screen readers hear the value, not the count
    expect(find.bySemanticsLabel('80'), findsOneWidget);
  });

  testWidgets('candlelight is drawn only at night, and never with calm motion', (tester) async {
    await tester.pumpWidget(host(const SizedBox(width: 200, height: 200, child: CandleLight())));
    expect(find.byType(DecoratedBox), findsNothing);
    await tester.pumpWidget(host(const SizedBox(width: 200, height: 200, child: CandleLight()), pal: Pal.night));
    expect(find.byType(DecoratedBox), findsOneWidget);
    await tester.pumpWidget(
      host(const SizedBox(width: 200, height: 200, child: CandleLight()), pal: Pal.night, calm: true),
    );
    expect(tester.hasRunningAnimations, isFalse);
  });

  test('a blow is drawn back and swung through: two poses of their own', () {
    expect(HeroPose.values, containsAll([HeroPose.windup, HeroPose.strike]));
    final garb = Jobs.byId('blade').garb;
    PixelArt art(HeroPose p) => heroArt(p, 0, weapon: 0, shield: 0, cloak: 0, garb: garb);
    final back = art(HeroPose.windup), through = art(HeroPose.strike);
    expect(back.grid, isNot(equals(through.grid)));
  });
}
