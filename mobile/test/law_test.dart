// Hukum Negeri: the grammar files read as Decrees, their memory follows the words' rules, and every kingdom's files
// are well formed (check_law.py guards the details in CI).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/data/law.dart';
import 'package:verbarium/data/store.dart';
import 'package:verbarium/engine/engine.dart';
import 'package:verbarium/engine/law_engine.dart';
import 'package:verbarium/ui/law.dart';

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

  test('facets: a Decree is sealed only when every side it trains is solid; old saves keep their seal', () {
    final law = LawEngine(store, book, clock: () => now);
    final d = book.tier(0)[1];
    final fs = LawEngine.facets(d);
    expect(fs.length, greaterThanOrEqualTo(2));
    Map<Facet, (int, int)> all(bool weakLast) => {for (final f in fs) f: (weakLast && f == fs.last ? 0 : 2, 2)};
    law.record(d, 9, 10, byFacet: all(false));
    for (var i = 0; i < 10; i++) {
      now = law.mem(d)!.due + Engine.day ~/ 2;
      law.record(d, 3, 3, byFacet: all(true));
    }
    expect(law.facetSolid(d, fs.first), isTrue);
    expect(law.facetSolid(d, fs.last), isFalse);
    expect(law.state(d, 0), LawState.learned, reason: 'one weak side keeps the seal away');
    // the review asks about the weak side first
    final review = law.round(d, seed: 4);
    expect(review.map((e) => LawEngine.facetOf(e.kind)), contains(fs.last));
    // a save from before facets: only the Decree's memory, solid → sealed
    final old = book.tier(0)[2];
    store.map('law')[old.id] = [40.0, now + 30 * Engine.day, 6, 0, now, 1, 4.0];
    expect(law.state(old, 0), LawState.sealed);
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

  test('every kingdom has laws in all seven tiers', () {
    for (final k in ['en', 'de', 'es', 'fr', 'pt']) {
      final b = bookOf(k);
      expect(b.decrees, isNotEmpty, reason: k);
      for (var t = 0; t <= Engine.maxRank; t++) {
        expect(b.tier(t).length, greaterThanOrEqualTo(6), reason: '$k tier $t');
      }
    }
  });

  test('every answer can be given on the screen it is asked on', () {
    for (final k in ['en', 'de', 'es', 'fr', 'pt']) {
      for (final d in bookOf(k).decrees) {
        for (final e in d.exs) {
          final w = '$k ${d.id} ${e.kind.name} ${e.f.first}';
          switch (e.kind) {
            // the form asked for is found in the model, accents and all
            case ExKind.write:
              expect(hasForm(e.f[1], e.f[0]), isTrue, reason: w);
            // the gap of a typed sentence is not empty and the sentence around it reads
            case ExKind.fill || ExKind.listen:
              expect(e.gap.$2.trim(), isNotEmpty, reason: w);
            // the wrong word is one word, and it can be found in the sentence to tap
            case ExKind.fix:
              final wrong = RegExp(r'\{(.+?)\}').firstMatch(e.f[0])!.group(1)!;
              expect(wrong.contains(' '), isFalse, reason: w);
            // a pair is two different sentences
            case ExKind.pair:
              expect(e.f[0].trim() == e.f[1].trim(), isFalse, reason: w);
            default:
          }
        }
      }
    }
  });

  test('every Decree is named and explained in all six languages', () {
    for (final k in ['en', 'de', 'es', 'fr', 'pt']) {
      for (final d in bookOf(k).decrees) {
        for (final l in ['id', 'en', 'es', 'fr', 'de', 'pt']) {
          expect(d.names[l], isNotNull, reason: '$k ${d.id} name $l');
          expect(d.rules[l], isNotNull, reason: '$k ${d.id} rule $l');
        }
      }
    }
  });

  test('a form is found as whole words, accents included', () {
    expect(hasForm('Ojalá llegue pronto.', 'ojalá'), isTrue);
    expect(hasForm('Amanhã vou à casa da avó.', 'à'), isTrue);
    expect(hasForm('Il a été vu.', 'a été'), isTrue);
    expect(hasForm('Ich hatte Hunger.', 'hat'), isFalse);
    expect(hasForm('I’ve been here.', "I have been"), isTrue);
  });
}
