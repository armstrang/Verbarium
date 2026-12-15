import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/data/deck.dart';
import 'package:verbarium/data/guild_model.dart';
import 'package:verbarium/data/store.dart';
import 'package:verbarium/engine/engine.dart';
import 'package:verbarium/engine/fsrs.dart';
import 'package:verbarium/engine/game.dart';
import 'package:verbarium/engine/guild_engine.dart';

import 'util.dart';

GuildBook loadGuildFromDisk(String realm) {
  final speak = <SpeakUnit>[];
  final listen = <ListenUnit>[];
  final read = <ReadUnit>[];
  final write = <WriteUnit>[];

  for (var t = 0; t <= 6; t++) {
    final sFile = Directory('assets/guild/speak/$realm')
        .listSync()
        .whereType<File>()
        .firstWhere((f) => f.uri.pathSegments.last.startsWith('$t-'));
    speak.addAll(GuildBook.parseSpeak(sFile.readAsStringSync(), t));

    final lFile = Directory('assets/guild/listen/$realm')
        .listSync()
        .whereType<File>()
        .firstWhere((f) => f.uri.pathSegments.last.startsWith('$t-'));
    listen.addAll(GuildBook.parseListen(lFile.readAsStringSync(), t));

    final rFile = Directory('assets/guild/read/$realm')
        .listSync()
        .whereType<File>()
        .firstWhere((f) => f.uri.pathSegments.last.startsWith('$t-'));
    read.addAll(GuildBook.parseRead(rFile.readAsStringSync(), t));

    final wFile = Directory('assets/guild/write/$realm')
        .listSync()
        .whereType<File>()
        .firstWhere((f) => f.uri.pathSegments.last.startsWith('$t-'));
    write.addAll(GuildBook.parseWrite(wFile.readAsStringSync(), t));
  }

  final examFile = File('assets/guild/exam/$realm.txt');
  final exams = GuildBook.parseExam(examFile.readAsStringSync(), realm);
  return GuildBook(kingdom: realm, speak: speak, listen: listen, read: read, write: write, exams: exams);
}

void main() {
  late int now;
  late Store store;
  final enBook = loadGuildFromDisk('en');

  setUp(() {
    now = DateTime(2026, 11, 10, 9).millisecondsSinceEpoch;
    store = Store(MemoryBackend());
  });

  test('all 5 kingdoms parse curated guild units across all 7 tiers and exam blueprints', () {
    for (final k in ['en', 'de', 'es', 'fr', 'pt']) {
      final b = loadGuildFromDisk(k);
      expect(b.speak, hasLength(42), reason: '$k speak');
      expect(b.listen, hasLength(42), reason: '$k listen');
      expect(b.read, hasLength(42), reason: '$k read');
      expect(b.write, hasLength(42), reason: '$k write');
      expect(b.exams.length, greaterThanOrEqualTo(2), reason: '$k exams');
    }
  });

  test('FSRS-6 progression, 04:00 day boundary, and same-day repeat guard', () {
    final g = GuildEngine(store, enBook, clock: () => now);
    final u = enBook.speakFor(0).first;

    final first = g.rate(u.id, GuildWing.speak, u.tier, Fsrs.good);
    expect(first.moved, isTrue);
    expect(first.xp, 10);
    expect(g.doneToday, 1);

    // Same study day before 04:00 next calendar day -> practice only, half XP, no FSRS advance
    now = DateTime(2026, 11, 11, 3, 30).millisecondsSinceEpoch;
    expect(GuildEngine.studyDay(now), GuildEngine.studyDay(DateTime(2026, 11, 10, 9).millisecondsSinceEpoch));
    final repeat = g.rate(u.id, GuildWing.speak, u.tier, Fsrs.again);
    expect(repeat.moved, isFalse);
    expect(repeat.xp, 1);
    expect(g.mem(u.id)!.reps, 1);
    final repeatGood = g.rate(u.id, GuildWing.speak, u.tier, Fsrs.good);
    expect(repeatGood.moved, isFalse);
    expect(repeatGood.xp, 5);

    // Advance past due date and verify due queue picks it up
    now = g.mem(u.id)!.due + Engine.day ~/ 2;
    expect(g.isDue(u.id), isTrue);
    expect(g.dueIds(GuildWing.speak, 0), contains(u.id));
    expect(g.nextPriority(0), (GuildWing.speak, u.id));
  });

  test('tier unlocking, banner filtering in Aldmere, and isolation from vocab/rank/stage', () {
    store.data['rank'] = 1;
    store.data['stage'] = 2;
    store.map('mem')['word_1'] = [12.0, now + Engine.day, 3, 0, now, 1];

    final g = GuildEngine(store, enBook, clock: () => now);
    expect(g.tierOpen(0, 1), isTrue);
    expect(g.tierOpen(2, 1), isTrue);
    expect(g.tierOpen(3, 1), isFalse);

    final toeflOnly = enBook.speak.where((u) => u.banner == 'toefl').toList();
    final ieltsOnly = enBook.speak.where((u) => u.banner == 'ielts').toList();
    if (toeflOnly.isNotEmpty) {
      expect(enBook.speakFor(toeflOnly.first.tier, banner: 'ielts'), isNot(contains(toeflOnly.first)));
    }
    if (ieltsOnly.isNotEmpty) {
      expect(enBook.speakFor(ieltsOnly.first.tier, banner: 'toefl'), isNot(contains(ieltsOnly.first)));
    }

    for (final u in enBook.readFor(1)) {
      g.rate(u.id, GuildWing.read, u.tier, Fsrs.good);
    }
    expect(store.data['rank'], 1);
    expect(store.data['stage'], 2);
    expect(store.map('mem').keys, ['word_1']);
  });

  test('exam history caps at 30 and Store v2 backup works with and without guild key', () {
    final g = GuildEngine(store, enBook, clock: () => now);
    for (var i = 0; i < 35; i++) {
      g.recordExam(mode: 'quick', tier: 1, score: 60 + i % 30, skills: {'r': 80, 'l': 75});
      now += 60000;
    }
    expect(g.examHistory, hasLength(30));

    final backupText = store.backupText(DateTime(2026, 11, 10));
    final parsed = Store.fromBackup(backupText)!;
    expect(parsed['v'], Store.schema);
    expect(parsed['guild'], isA<Map>());

    // Legacy v2 backup without 'guild' key also restores cleanly
    final withoutGuild = Map<String, dynamic>.from(store.data)..remove('guild');
    final restored = Store(MemoryBackend(json.encode(withoutGuild)));
    expect(GuildEngine(restored, enBook, clock: () => now).doneToday, 0);
  });

  test('Game.recordGuild caps Build signals at 6/day and logs guild_exam with score and label', () {
    final deck = Deck(coreWords(), Deck.parseCollocs(File('assets/deck/collocations.txt').readAsStringSync()));
    final e = Engine(store, deck, clock: () => now);
    final game = Game(store, e);

    for (var i = 0; i < 8; i++) {
      game.recordGuild('speak', score: 90, xp: 10, speed: 85);
    }
    final gameMap = store.map('game');
    expect(gameMap['gn'], 6);

    game.recordGuild('exam', score: 88, xp: 40, examDone: true, examLabel: 'TOEFL iBT');
    final ev = e.events.first;
    expect(ev['k'], 'guild_exam');
    expect(ev['s'], 88);
    expect(ev['m'], 'TOEFL iBT');
  });
}
