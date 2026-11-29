import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/data/deck.dart';

import 'util.dart';

import 'package:verbarium/data/store.dart';
import 'package:verbarium/engine/engine.dart';
import 'package:verbarium/engine/game.dart';
import 'package:verbarium/ui/run.dart' show nearMeaning;

Deck deck() => Deck(coreWords(), Deck.parseCollocs(File('assets/deck/collocations.txt').readAsStringSync()));

void main() {
  late int now;
  late Store store;
  late Engine e;
  late Game g;
  final d = deck();

  setUp(() {
    now = DateTime(2026, 11, 10, 9).millisecondsSinceEpoch;
    store = Store(MemoryBackend());
    e = Engine(store, d, clock: () => now);
    g = Game(store, e);
  });

  test('a gap pays 10 unaided, 7 after the hint button, 5 after a slip; bonuses are flat and add nothing else', () {
    final w = d.words.firstWhere((x) => x.tier == 3);
    final clean = g.onAnswer(w, Quiz.cloze, Grade.clean, 9000).xp;
    g.combo = 0;
    final hinted = g.onAnswer(w, Quiz.cloze, Grade.helped, 9000, hinted: true).xp;
    g.combo = 0;
    final slip = g.onAnswer(w, Quiz.cloze, Grade.helped, 9000, err: 's').xp;
    g.combo = 0;
    final miss = g.onAnswer(w, Quiz.cloze, Grade.wrong, 9000, err: 'm').xp;
    expect([clean, hinted, slip, miss], [10, 7, 5, 0]);
    final xp = g.xp;
    final combo = g.combo;
    expect(g.bonus(5).xp, 5);
    expect(g.bonus(1).xp, 1);
    expect(g.xp, xp + 6);
    expect(g.combo, combo, reason: 'a bonus leaves the combo alone');
    expect(g.bonus(0).xp, 0);
  });

  test('the same word again on the same day pays half; an honest "I don’t know" holds the combo, a wrong guess breaks it', () {
    final w = d.words.firstWhere((x) => x.tier == 3);
    expect(g.onAnswer(w, Quiz.cloze, Grade.clean, 9000).xp, 10);
    g.combo = 0;
    expect(g.onAnswer(w, Quiz.cloze, Grade.clean, 9000, repeat: true).xp, 5);
    g.combo = 5;
    g.onAnswer(w, Quiz.cloze, Grade.wrong, 9000, err: 'm', honest: true);
    expect(g.combo, 5);
    g.onAnswer(w, Quiz.cloze, Grade.wrong, 9000, err: 'm');
    expect(g.combo, 0);
  });

  test('cramming pays less than spacing: five answers in one day earn less than one a day for five days', () {
    final words = d.words.where((x) => x.tier == 3).take(5).toList();
    int run(bool spaced) {
      final st = Store(MemoryBackend());
      var t = DateTime(2026, 11, 2, 9).millisecondsSinceEpoch;
      final en = Engine(st, d, clock: () => t);
      final ga = Game(st, en);
      for (final w in words) {
        en.answer(w, Grade.clean); // met
        en.answer(w, Grade.clean); // first gap
      }
      t += Engine.day;
      final before = ga.xp;
      for (var round = 0; round < 5; round++) {
        for (final w in words) {
          en.answer(w, Grade.clean);
          ga.combo = 0;
          ga.onAnswer(w, Quiz.cloze, Grade.clean, 9000, counted: en.lastCounted, repeat: en.lastRepeat);
        }
        t += spaced ? Engine.day : 60000;
      }
      return ga.xp - before;
    }

    expect(run(false), lessThan(run(true)));
  });

  test('the harvest: a word solid for the first time pays once, and old solid words are not paid again', () {
    final w = d.words.firstWhere((x) => x.tier == 3);
    e.answer(w, Grade.clean); // met
    var harvests = 0, extra = 0;
    for (var i = 0; i < 12 && harvests == 0; i++) {
      e.answer(w, Grade.clean);
      final r = g.onAnswer(w, Quiz.cloze, Grade.clean, 9000, counted: e.lastCounted, repeat: e.lastRepeat);
      if (r.harvest) {
        harvests++;
        extra = r.news.where((n) => n.contains('Panen')).length;
      }
      now = e.mem(w)!.due + Engine.day;
    }
    expect(harvests, 1);
    expect(extra, 1);
    expect(g.harvested, contains(w.id));
    e.answer(w, Grade.clean);
    expect(g.onAnswer(w, Quiz.cloze, Grade.clean, 9000, counted: e.lastCounted).harvest, isFalse);
  });

  test('last week’s ledger shows once in a new week, and only after a week with study', () {
    // 10 Nov 2026 is a Tuesday: nothing was studied the week before
    expect(g.ledger, isNull);
    e.answer(e.freshWords(1).single, Grade.clean);
    now += 7 * Engine.day;
    final l = g.ledger;
    expect(l, isNotNull);
    expect(l!.fresh, 1);
    expect(l.days, 1);
    g.closeLedger();
    expect(g.ledger, isNull);
  });

  test('every tenth level is written in the Chronicle', () {
    final before = e.events.where((ev) => ev['k'] == 'level').length;
    g.bonus(Game.xpFor(10));
    expect(e.events.where((ev) => ev['k'] == 'level').length, before + 1);
  });

  test('how much of the meaning a gap shows: new words always, then less with each level', () {
    Word at(int tier) => d.words.firstWhere((x) => x.tier == tier);
    expect(Engine.hintLevel(at(4), true, false), 0, reason: 'a new word is introduced with its meaning');
    expect(Engine.hintLevel(at(1), false, false), 0, reason: 'A1–A2 keep the meaning');
    expect(Engine.hintLevel(at(2), false, false), 1, reason: 'B1: the first letter in the gap');
    expect(Engine.hintLevel(at(3), false, false), 1, reason: 'B2: the first letter in the gap');
    expect(Engine.hintLevel(at(4), false, false), 2, reason: 'C1: the gap alone');
    expect(Engine.hintLevel(at(6), false, false), 2);
    expect(Engine.hintLevel(at(5), false, true), 0, reason: 'through English the definition is the cue');
  });

  test('collocations parse with one right partner and three wrong ones', () {
    expect(d.collocs.length, greaterThan(70));
    for (final c in d.collocs) {
      expect(c.wrong.length, 3, reason: c.id);
      expect(c.wrong.contains(c.correct), isFalse, reason: c.id);
      expect(c.tier, inInclusiveRange(1, Deck.tiers));
    }
  });

  test('experience: the gap pays most, a combo and a fast answer add to it, levels follow', () {
    final w = e.freshWords(1).single;
    expect(g.level, 1);
    final choice = g.onAnswer(w, Quiz.choice, Grade.clean, 3000, fresh: true);
    final cloze = g.onAnswer(w, Quiz.cloze, Grade.clean, 9000);
    final fast = g.onAnswer(w, Quiz.cloze, Grade.clean, 3000);
    expect(choice.xp, 3);
    expect(cloze.xp, 10);
    expect(fast.crit, isTrue);
    expect(fast.xp, greaterThan(cloze.xp));
    expect(g.onAnswer(w, Quiz.cloze, Grade.wrong, 3000, err: 'm').xp, 0);
    expect(g.combo, 0);
    for (var i = 0; i < 10; i++) {
      g.onAnswer(w, Quiz.cloze, Grade.clean, 9000);
    }
    expect(g.level, greaterThan(1));
    expect(g.bestCombo, 10);
    expect(g.earned, contains('first'));
  });

  test('a day has three quests made from what is in front of the learner; rewards are claimed once', () {
    final qs = g.daily;
    expect(qs.length, 3);
    expect(qs.any((q) => q.id == 'new'), isTrue, reason: 'a beginner has new words and nothing to review');
    expect(qs.any((q) => q.id == 'rev'), isFalse);
    final q = qs.firstWhere((q) => q.id == 'new');
    final ws = e.freshWords(q.goal);
    for (final w in ws) {
      e.answer(w, Grade.clean, quiz: Quiz.choice);
      g.onAnswer(w, Quiz.choice, Grade.clean, 2000, fresh: true);
    }
    expect(g.daily.firstWhere((x) => x.id == 'new').done, isTrue);
    final before = g.xp;
    g.claim(g.daily.firstWhere((x) => x.id == 'new'));
    expect(g.xp, before + q.xp);
    g.claim(g.daily.firstWhere((x) => x.id == 'new'));
    expect(g.xp, before + q.xp);

    // survives a restart, and a new day brings new quests
    store.flush();
    final again = Game(store, e);
    expect(again.daily.firstWhere((x) => x.id == 'new').claimed, isTrue);
    now += Engine.day;
    expect(again.daily.every((x) => !x.claimed), isTrue);
  });

  test('every stage has its enemy; a win drops gear that is worn at once', () {
    expect(g.enemy!.name, 'Serigala Hutan');
    expect(g.enemyIsBoss, isFalse);
    expect(g.owned, ['w0']);
    final news = g.onVictory(0, 0, false, false);
    expect(news.any((n) => n.contains('Perisai kayu')), isTrue);
    expect(g.equipped('shield'), 's1');
    expect(g.tone('shield'), 0);
    store.data['stage'] = 2;
    expect(g.enemy!.name, 'Kepala Bandit');
    expect(g.enemyIsBoss, isTrue);
    final boss = g.onVictory(0, 2, true, true);
    expect(boss.any((n) => n.contains('Senjata besi')), isTrue);
    expect(g.earned, containsAll(['boss1', 'perfect']));
    store.data['rank'] = Engine.maxRank;
    expect(g.enemy, isNull);
    for (final row in Game.enemies) {
      expect(row.length, 3);
      expect(row[2].boss, isTrue);
    }
  });

  test('the weakest side is named once there is enough to go on', () {
    expect(g.weakness(), isNull);
    final w = d.tier(1).first;
    for (var i = 0; i < 10; i++) {
      g.onAnswer(w, Quiz.cloze, Grade.helped, 8000, err: 's');
    }
    expect(g.weakness(), contains('Ejaan'));
    expect(g.advice(), isNotEmpty);
    expect(g.winChance(), inInclusiveRange(1, 99));
  });

  test('the figures stay between 0 and 100', () {
    for (final v in [g.memory, g.accuracy, g.speed, g.diligence]) {
      expect(v, inInclusiveRange(0, 100));
    }
    final w = e.freshWords(1).single;
    e.answer(w, Grade.clean);
    g.onAnswer(w, Quiz.cloze, Grade.clean, 4000, fresh: true);
    expect(g.accuracy, 100);
    expect(g.speed, 100);
    expect(g.diligence, greaterThan(0));
  });

  test('C1–C2: a word of the same kind and a shared sense earns a second chance, other words do not', () {
    final ali = d.byId['alleviate']!;
    expect(ali.tier, greaterThanOrEqualTo(4));
    expect(nearMeaning(d, ali, 'ease'), isTrue, reason: 'both "meringankan"');
    expect(nearMeaning(d, ali, 'relieve'), isTrue, reason: 'a word of another title counts too');
    expect(nearMeaning(d, ali, 'house'), isFalse);
    expect(nearMeaning(d, ali, 'alleviate'), isFalse, reason: 'the word itself is simply right');
    final relieve = d.byId['relieve']!;
    expect(nearMeaning(d, relieve, 'alleviate'), isFalse, reason: 'below C1 the first letter already helps');
  });

  test('rarity follows the hold of a word, from Common to Legendary', () {
    final w = d.tier(1).first;
    expect(e.rarity(w), 0);
    for (final (st, df, r) in [
      (3.0, 5.0, 1),
      (10.0, 5.0, 2),
      (30.0, 5.0, 3),
      (100.0, 5.0, 4),
      (200.0, 5.0, 5),
      (200.0, 9.0, 4),
    ]) {
      store.map('mem')[w.id] = [st, now + Engine.day, 3, 0, now, 1, df];
      e = Engine(store, d, clock: () => now);
      expect(e.rarity(w), r, reason: '$st days, difficulty $df');
    }
    expect(e.rarities[4], 1);
  });

  test('a Nemesis is beaten by two clean gaps on two days of review, and a miss starts it over', () {
    final w = d.tier(1).first;
    store.map('mem')[w.id] = [2.0, now - 1, 9, 5, now - 3 * Engine.day, 0, 8.0];
    e = Engine(store, d, clock: () => now);
    g = Game(store, e);
    expect(g.isNemesis(w), isTrue);
    expect(g.nemeses, contains(w));
    g.onAnswer(w, Quiz.cloze, Grade.clean, 6000, counted: true);
    g.onAnswer(w, Quiz.cloze, Grade.wrong, 6000, counted: true, err: 'm');
    g.onAnswer(w, Quiz.cloze, Grade.clean, 6000, counted: true);
    expect(g.isNemesis(w), isTrue, reason: 'the miss started it over');
    final xp = g.xp;
    final r = g.onAnswer(w, Quiz.cloze, Grade.clean, 6000, counted: true);
    expect(g.isNemesis(w), isFalse);
    expect(g.beaten, contains(w.id));
    expect(r.news.join(), contains('Nemesis'));
    expect(g.xp - xp, greaterThanOrEqualTo(25));
    expect(e.events.first['k'], 'nemesis');
  });

  test('days away fill a rested pool that doubles experience until it is spent', () {
    final w = d.tier(1).first;
    g.onAnswer(w, Quiz.cloze, Grade.clean, 9000);
    expect(g.rested, 0);
    now += 4 * Engine.day;
    final xp = g.xp;
    g.combo = 0;
    final r = g.onAnswer(w, Quiz.cloze, Grade.clean, 9000);
    expect(r.xp, 20, reason: 'ten for the gap, and ten more from the pool');
    expect(g.xp - xp, 20);
    expect(g.rested, 3 * 60 - 10);
  });
}
