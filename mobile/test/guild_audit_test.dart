import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/app/home_widget.dart';
import 'package:verbarium/data/deck.dart';
import 'package:verbarium/data/guild_model.dart';
import 'package:verbarium/data/store.dart';
import 'package:verbarium/engine/engine.dart';
import 'package:verbarium/engine/fsrs.dart';
import 'package:verbarium/engine/game.dart';
import 'package:verbarium/engine/guild_engine.dart';

import 'util.dart';

class _CountingBackend implements Backend {
  String? text;
  int saves = 0;
  @override
  String? load() => text;
  @override
  void save(String t) {
    text = t;
    saves++;
  }
}

void main() {
  test('studyDay 04:00 boundary keeps freshToday and _log consistent across midnight (23:50 -> 00:15 -> 04:05)', () {
    final store = Store(MemoryBackend());
    store.map('set')['perDay'] = 10;
    final deck = Deck(coreWords(), Deck.parseCollocs(File('assets/deck/collocations.txt').readAsStringSync()));
    var clock = DateTime(2026, 11, 10, 23, 50).millisecondsSinceEpoch;
    final eng = Engine(store, deck, clock: () => clock);

    // Meet 4 new words at 23:50
    for (var i = 0; i < 4; i++) {
      eng.answer(deck.tier(1)[i], Grade.clean, quiz: Quiz.choice);
    }
    expect(eng.freshToday, 6);

    // Continue at 00:15 next calendar day (still same studyDay before 04:00)
    clock = DateTime(2026, 11, 11, 0, 15).millisecondsSinceEpoch;
    expect(eng.freshToday, 6, reason: 'must not double-grant new words at midnight before 04:00');
    eng.answer(deck.tier(1)[4], Grade.clean, quiz: Quiz.choice);
    expect(eng.freshToday, 5);

    // Roll over past 04:00 -> fresh quota resets cleanly
    clock = DateTime(2026, 11, 11, 4, 5).millisecondsSinceEpoch;
    expect(eng.freshToday, 10);
  });

  test('GuildEngine.rate and recordExam flush immediately to prevent loss on quick force-kill', () {
    final backend = _CountingBackend();
    final store = Store(backend);
    final book = GuildBook(
      kingdom: 'en',
      speak: [
        SpeakUnit(
          id: 'en-spk-test-0',
          tier: 0,
          banner: 'both',
          mode: 'read_aloud',
          titles: const {'en': 'Test'},
          prompts: const {'en': 'Read'},
          say: 'Hello world',
          accept: const ['hello world'],
          tips: const {'en': 'Clear'},
        ),
      ],
      listen: const [],
      read: const [],
      write: const [],
      exams: const [],
    );
    final now = DateTime(2026, 11, 10, 9).millisecondsSinceEpoch;
    final g = GuildEngine(store, book, clock: () => now);

    g.rate('en-spk-test-0', GuildWing.speak, 0, Fsrs.good);
    expect(backend.saves, 1, reason: 'rate() must flush immediately');

    g.recordExam(mode: 'quick', tier: 0, score: 85, skills: const {'s': 85});
    expect(backend.saves, 2, reason: 'recordExam() must flush immediately');

    final deck = Deck(coreWords(), Deck.parseCollocs(File('assets/deck/collocations.txt').readAsStringSync()));
    final eng = Engine(store, deck, clock: () => now);
    final game = Game(store, eng);
    game.recordGuild('exam', score: 85, xp: 20, examDone: true, examLabel: 'IELTS Academic');
    expect(backend.saves, 3, reason: 'recordGuild() must flush XP and guild_exam Chronicle event immediately');
  });

  test('late-night (01:30 AM) HomeWidget answers and Game.daily stay aligned on 04:00 studyDay', () {
    final store = Store(MemoryBackend());
    final deck = Deck(coreWords(), Deck.parseCollocs(File('assets/deck/collocations.txt').readAsStringSync()));
    var clock = DateTime(2026, 11, 10, 23, 50).millisecondsSinceEpoch;
    final eng = Engine(store, deck, clock: () => clock);
    final game = Game(store, eng);

    final qBeforeMidnight = game.daily;
    expect(qBeforeMidnight, isNotEmpty);

    // Move to 01:30 AM next calendar day (still same studyDay before 04:00)
    clock = DateTime(2026, 11, 11, 1, 30).millisecondsSinceEpoch;
    expect((store.map('game')['dq'] as Map)['k'], Engine.studyDay(clock));
    expect([for (final q in game.daily) q.id], [for (final q in qBeforeMidnight) q.id]);

    // 10 widget answers at 01:30 AM count for the active studyDay streak
    final answers = [
      for (var i = 0; i < 10; i++) {'k': 'en', 'id': deck.words.first.id, 'ok': true, 't': clock},
    ];
    HomeWidget.applyTo(root: store, realm: 'en', deck: deck, engine: eng, game: game, answers: answers);
    expect(eng.streak, 1, reason: '10 widget answers at 01:30 AM must align with Engine._streak studyDay');
  });

  test('Guild unit and exam completions keep the shared streak across kingdoms without touching vocab or rank', () {
    final root = Store(MemoryBackend());
    final frStore = root.realm('fr');
    final deck = Deck(coreWords(), Deck.parseCollocs(File('assets/deck/collocations.txt').readAsStringSync()));
    var clock = DateTime(2026, 11, 10, 21, 0).millisecondsSinceEpoch;
    final enEng = Engine(root, deck, clock: () => clock);
    final frEng = Engine(frStore, deck, clock: () => clock);
    final book = GuildBook(
      kingdom: 'fr',
      speak: [
        SpeakUnit(
          id: 'fr-spk-streak-0',
          tier: 0,
          banner: 'both',
          mode: 'read_aloud',
          titles: const {'en': 'Test'},
          prompts: const {'en': 'Read'},
          say: 'Bonjour',
          accept: const ['bonjour'],
          tips: const {'en': 'Clear'},
        ),
      ],
      listen: const [],
      read: const [],
      write: const [],
      exams: const [],
    );
    final frGuild = GuildEngine(frStore, book, clock: () => clock);

    expect(enEng.streak, 0);
    expect(frEng.streak, 0);
    final initialFresh = enEng.freshToday;

    // Complete 1 Guild unit in Beaumarais (fr) -> streak lights up across all kingdoms
    frGuild.rate('fr-spk-streak-0', GuildWing.speak, 0, Fsrs.good);
    expect(frEng.streak, 1);
    expect(enEng.streak, 1);

    // Move to 01:30 AM next calendar day (still same studyDay before 04:00) -> still 1 day
    clock = DateTime(2026, 11, 11, 1, 30).millisecondsSinceEpoch;
    frGuild.rate('fr-spk-streak-0', GuildWing.speak, 0, Fsrs.good);
    expect(enEng.streak, 1);

    // Move to next studyDay after 04:00 and finish a Guild exam -> streak becomes 2
    clock = DateTime(2026, 11, 11, 9, 0).millisecondsSinceEpoch;
    frGuild.recordExam(mode: 'quick', tier: 0, score: 80, skills: const {'s': 80});
    expect(enEng.streak, 2);
    expect(frEng.streak, 2);

    // Vocabulary FSRS, freshToday gate, and rank remain untouched
    expect(enEng.freshToday, initialFresh);
    expect(enEng.seenTotal, 0);
    expect(enEng.rank, 0);
    expect(frEng.seenTotal, 0);
    expect(frEng.rank, 0);
  });
}
