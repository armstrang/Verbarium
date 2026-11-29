// Hukum Negeri: the grammar files read as Decrees, their memory follows the words' rules, and every kingdom's files
// are well formed (check_law.py guards the details in CI).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/data/law.dart';
import 'package:verbarium/data/store.dart';
import 'package:verbarium/engine/engine.dart';
import 'package:verbarium/engine/law_engine.dart';

LawBook bookOf(String kingdom) {
  final decrees = <Decree>[];
  final files =
      Directory('assets/law/$kingdom').listSync().whereType<File>().where((f) => f.path.endsWith('.txt')).toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final tier = int.parse(f.uri.pathSegments.last.split('-').first);
    decrees.addAll(LawBook.parse(f.readAsStringSync(), tier));
  }
  return LawBook(kingdom, decrees);
}

void main() {
  late int now;
  late Store store;
  final book = bookOf('en');

  setUp(() {
    now = DateTime(2026, 11, 10, 9).millisecondsSinceEpoch;
    store = Store(MemoryBackend());
  });

  test('the files read as Decrees with a name, a rule, a tale and at least four kinds of exercise', () {
    expect(book.tier(0), isNotEmpty);
    for (final d in book.decrees) {
      expect(d.names['en'], isNotNull, reason: d.id);
      expect(d.rules['id'], isNotNull, reason: d.id);
      expect(d.story, contains('['), reason: d.id);
      expect(d.kinds.length, greaterThanOrEqualTo(4), reason: d.id);
    }
  });

  test('Decrees open in order within the tiers open to the title held, up to one above', () {
    final law = LawEngine(store, book, clock: () => now);
    final first = book.tier(0)[0], second = book.tier(0)[1];
    expect(law.state(first, 0), LawState.open);
    expect(law.state(second, 0), LawState.locked);
    law.record(first, 8, 10);
    expect(law.state(second, 0), LawState.open);
    if (book.tier(2).isNotEmpty) expect(law.state(book.tier(2)[0], 0), LawState.locked);
  });

  test('a learning round mixes at least four kinds; a review takes three of different kinds', () {
    final law = LawEngine(store, book, clock: () => now);
    final d = book.tier(0).first;
    final learn = law.round(d, learning: true, seed: 1);
    expect({for (final e in learn) e.kind}.length, greaterThanOrEqualTo(4));
    final review = law.round(d, seed: 2);
    expect(review, hasLength(3));
    expect({for (final e in review) e.kind}, hasLength(3));
  });

  test('memory: only the first round of a study day counts; a Decree reviewed well over time is sealed', () {
    final law = LawEngine(store, book, clock: () => now);
    final d = book.tier(0).first;
    expect(law.record(d, 10, 10), isTrue);
    expect(law.record(d, 0, 10), isFalse, reason: 'the same study day');
    expect(law.due(), isEmpty);
    for (var i = 0; i < 8 && law.state(d, 0) != LawState.sealed; i++) {
      now = law.mem(d)!.due + Engine.day ~/ 2;
      expect(law.due(), contains(d));
      law.record(d, 3, 3);
    }
    expect(law.state(d, 0), LawState.sealed);
  });

  test('a hearing asks twelve questions from every Decree of the tier, and passing seals the tier', () {
    final law = LawEngine(store, book, clock: () => now);
    expect(law.canHear(0), isFalse);
    for (final d in book.tier(0)) {
      law.record(d, 8, 10);
    }
    expect(law.canHear(0), isTrue);
    final qs = law.hearing(0, seed: 3);
    expect(qs, hasLength(LawEngine.hearingSize));
    expect({for (final q in qs) q.$1.id}.length, greaterThanOrEqualTo(book.tier(0).length.clamp(1, 6)));
    law.passHearing(0);
    expect(law.sealedTier(0), isTrue);
  });

  test('a wrong form in a gap points to the law of that form', () {
    expect(LawEngine.slipKind('v', 'walk', 'walked'), 'past');
    expect(LawEngine.slipKind('v', 'go', 'went'), 'past');
    expect(LawEngine.slipKind('v', 'walk', 'walking'), 'ing');
    expect(LawEngine.slipKind('v', 'work', 'works'), 'third');
    expect(LawEngine.slipKind('n', 'city', 'cities'), 'plural');
    expect(LawEngine.slipKind('adj', 'big', 'bigger'), 'comparative');
    expect(book.forSlip('plural'), isNotNull);
  });

  test('every kingdom with laws has them in all seven tiers once written', () {
    for (final k in ['en', 'de', 'es', 'fr', 'pt']) {
      final b = bookOf(k);
      if (b.decrees.isEmpty) continue;
      for (var t = 0; t <= Engine.maxRank; t++) {
        expect(b.tier(t).length, greaterThanOrEqualTo(6), reason: '$k tier $t');
      }
    }
  }, skip: 'enabled once every tier is written');
}
