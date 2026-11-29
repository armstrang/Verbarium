// The app keeps one tempo: every timing of the screens is a token in Dur (lib/ui/theme.dart), so a change of pace is
// made in one place, and a movement made with Dur.of honours calm motion. A clock of the game (a trial's seconds) is
// not motion and says so on its line.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
