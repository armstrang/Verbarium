import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/data/guild_model.dart';
import 'package:verbarium/engine/fsrs.dart';
import 'package:verbarium/engine/writing_check.dart';

void main() {
  test('Layer 1 validates word counts, inflected keyword groups, and anti-copy overlap', () {
    const rule = WriteRule(
      minWords: 12,
      maxWords: 40,
      keywords: [
        ['budget', 'budgets'],
        ['reduce', 'reduces', 'reducing', 'reduced'],
      ],
    );
    const prompt = 'Explain how the municipal committee planned transit improvements cleanly.';

    final short = WritingCheck.checkLayer1('Short note about budget.', rule, prompt: prompt);
    expect(short.tooShort, isTrue);
    expect(short.lengthOk, isFalse);
    expect(short.passed, isFalse);

    final longText = List.filled(45, 'word').join(' ');
    final over = WritingCheck.checkLayer1(longText, rule, prompt: prompt);
    expect(over.tooLong, isTrue);
    expect(over.passed, isFalse);

    final good = WritingCheck.checkLayer1(
      'Reviewing regional budgets carefully reduced delays while keeping service steady across busy corridors every weekday.',
      rule,
      prompt: prompt,
    );
    expect(good.lengthOk, isTrue);
    expect(good.keywords.every((k) => k.met), isTrue);
    expect(good.antiCopyOk, isTrue);
    expect(good.passed, isTrue);

    final copied = WritingCheck.checkLayer1(
      'Municipal committee planned transit improvements cleanly for municipal committee planned transit improvements.',
      rule,
      prompt: prompt,
    );
    expect(copied.antiCopyOk, isFalse);
    expect(copied.passed, isFalse);
  });

  test('Layer 2 caps FSRS grade when Layer 1 fails and grades 3-check rubric fairly', () {
    const rule = WriteRule(minWords: 5, maxWords: 30, keywords: [['policy']]);
    final failL1 = WritingCheck.checkLayer1('Only three words', rule);
    final passL1 = WritingCheck.checkLayer1('The updated city policy builds trust among commuting neighbours.', rule);

    expect(WritingCheck.gradeLayer2(failL1, [true, true, true]).fsrsGrade, Fsrs.again);
    expect(WritingCheck.gradeLayer2(passL1, [true, true, true]).fsrsGrade, Fsrs.good);
    expect(WritingCheck.gradeLayer2(passL1, [true, true, false]).fsrsGrade, Fsrs.hard);
    expect(WritingCheck.gradeLayer2(passL1, [true, false, false]).fsrsGrade, Fsrs.again);
  });

  test('all 210 curated writing model answers pass their own Layer-1 rules', () {
    var count = 0;
    for (final k in ['en', 'de', 'es', 'fr', 'pt']) {
      for (final f in Directory('assets/guild/write/$k').listSync().whereType<File>()) {
        final tier = int.parse(f.uri.pathSegments.last.split('-').first);
        for (final u in GuildBook.parseWrite(f.readAsStringSync(), tier)) {
          count++;
          final res = WritingCheck.checkLayer1(u.model, u.rule, prompt: u.prompt);
          expect(res.passed, isTrue, reason: '${u.id}: words=${res.words} antiCopy=${res.antiCopyOk}');
        }
      }
    }
    expect(count, 210);
  });

  test('WritingCheck.diagnose catches mechanics, grammar, connectors, and diacritics offline', () {
    final enBad = WritingCheck.diagnose(
      "i think he don't like the the plan because it feels rushed",
      kingdom: 'en',
      tier: 2,
    );
    final enCodes = [for (final h in enBad.hints) h.code];
    expect(enCodes, containsAll(['cap_start', 'end_punct', 'dup_word', 'en_cap_i', 'en_sv_agree']));
    expect(enBad.styleScore, lessThan(60));

    final enClean = WritingCheck.diagnose(
      'Affordable buses help commuters save money. However, cities must also maintain punctual routes so riders trust the network.',
      kingdom: 'en',
      tier: 3,
    );
    expect(enClean.hints, isEmpty);
    expect(enClean.hasConnector, isTrue);
    expect(enClean.styleScore, 100);

    final deDiag = WritingCheck.diagnose(
      'Ich lerne jeden tag fuer die pruefung weil das sehr wichtig ist.',
      kingdom: 'de',
      tier: 2,
    );
    final deCodes = [for (final h in deDiag.hints) h.code];
    expect(deCodes, containsAll(['diacritic', 'de_nouns']));
  });
}
