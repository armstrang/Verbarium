import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/engine/fsrs.dart';
import 'package:verbarium/engine/speak_match.dart';

void main() {
  test('exact and near-exact spoken matches award Fsrs.good', () {
    final res = SpeakMatch.evaluate(
      ['Good morning, how may I help you today?'],
      'Good morning, how may I help you today?',
    );
    expect(res.ratio, 1.0);
    expect(res.fsrsGrade, Fsrs.good);
    expect(res.xp, 10);
    expect(res.diff.every((d) => d.matched), isTrue);
  });

  test('partial matches grade Fsrs.hard and poor or empty matches grade Fsrs.again', () {
    final partial = SpeakMatch.evaluate(
      ['Please bring the report tomorrow'],
      'Please bring the weekly report tomorrow morning.',
    );
    expect(partial.ratio, inInclusiveRange(0.65, 0.849));
    expect(partial.fsrsGrade, Fsrs.hard);
    expect(partial.xp, 6);

    final poor = SpeakMatch.evaluate(['completely wrong words'], 'The library closes at nine sharp.');
    expect(poor.ratio, lessThan(0.65));
    expect(poor.fsrsGrade, Fsrs.again);

    final empty = SpeakMatch.evaluate([], 'Hello there.');
    expect(empty.ratio, 0);
    expect(empty.fsrsGrade, Fsrs.again);
  });

  test('normalizes English contractions, accept variants, and French/DE/ES/PT diacritics', () {
    final en = SpeakMatch.evaluate(["I'm ready and I don't mind"], 'I am ready and I do not mind');
    expect(en.ratio, 1.0);

    final accept = SpeakMatch.evaluate(
      ['Could I get the bill please'],
      'May I have the check, please?',
      accept: ['Could I get the bill, please?'],
    );
    expect(accept.ratio, 1.0);
    expect(accept.fsrsGrade, Fsrs.good);

    final fr = SpeakMatch.evaluate(
      ['l ecole est ouverte aujourdhui s il vous plait'],
      'L’école est ouverte aujourd’hui, s’il vous plaît.',
    );
    expect(fr.ratio, greaterThanOrEqualTo(0.85));
    expect(fr.fsrsGrade, Fsrs.good);

    final de = SpeakMatch.evaluate(
      ['die Strasse ist groessenteils fuer Busse frei'],
      'Die Straße ist größtenteils für Busse frei.',
    );
    expect(de.ratio, greaterThanOrEqualTo(0.70));

    final esPt = SpeakMatch.evaluate(
      ['manana presentaremos la solucion en Sao Paulo'],
      'mañana presentaremos la solución en São Paulo',
    );
    expect(esPt.ratio, greaterThanOrEqualTo(0.90));
    expect(esPt.fsrsGrade, Fsrs.good);
  });

  test('Shadowing fallback self-grade maps cleanly without fabricating STT ratios', () {
    final good = SpeakMatch.fromShadowSelfGrade(Fsrs.good, 'Guten Morgen');
    final again = SpeakMatch.fromShadowSelfGrade(Fsrs.again, 'Guten Morgen');
    expect(good.xp, 10);
    expect(good.bestTranscript, isEmpty);
    expect(again.xp, 2);
    expect(again.diff.every((d) => !d.matched), isTrue);
  });

  test('3-state word diff detects phonetic near-misses and extracts weakWords', () {
    final res = SpeakMatch.evaluate(
      ['Good morning please bring warm bred'],
      'Good morning please bring warm bread today',
    );
    final breadTok = res.diff.firstWhere((d) => d.word == 'bread');
    final todayTok = res.diff.firstWhere((d) => d.word == 'today');
    expect(breadTok.state, SpeakTokenState.close);
    expect(breadTok.heard, 'bred');
    expect(todayTok.state, SpeakTokenState.missed);
    expect(res.weakWords, containsAll(['bread', 'today']));
    expect(res.exactCount, 5);
    expect(res.closeCount, 1);
    expect(res.missedCount, 1);
  });
}
