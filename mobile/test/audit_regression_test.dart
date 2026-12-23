import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/app/app.dart';
import 'package:verbarium/app/home_widget.dart';
import 'package:verbarium/data/store.dart';
import 'package:verbarium/data/deck.dart';
import 'package:verbarium/data/law.dart';
import 'package:verbarium/engine/engine.dart';
import 'package:verbarium/engine/game.dart';
import 'package:verbarium/engine/jobs.dart';
import 'package:verbarium/ui/pixel.dart';
import 'package:verbarium/ui/theme.dart';

import 'util.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final start = DateTime(2026, 1, 1, 12).millisecondsSinceEpoch;
  test('A1 invalid state and a valid backup', () {
    final dir = Directory.systemTemp.createTempSync('verbarium-audit-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final main = File('${dir.path}/state.json'), bak = File('${dir.path}/state.json.bak');
    main.writeAsStringSync('{"v":2,');
    bak.writeAsStringSync('{"v":2,"rank":5}');
    final s = Store(FileBackend(dir));
    expect(s.integer('rank'), 5);
    for (int i = 0; i < 2; i++) {
      expect(s.flush(), isTrue);
      expect(Store(FileBackend(dir)).integer('rank'), 5);
      expect(jsonDecode(bak.readAsStringSync())['rank'], 5);
    }
    main.writeAsStringSync('{"v":2,"mem":{"x":["bad",0,0,0,0,0]}}');
    expect(Store(FileBackend(dir)).integer('rank'), 5);
    expect(dir.listSync().where((e) => e.path.contains('.invalid-')), hasLength(2));
  });
  test('A1b save failure keeps changes and retry writes them', () {
    final dir = Directory.systemTemp.createTempSync('verbarium-audit-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/not-a-folder')..writeAsStringSync('existing file');
    final b = FileBackend(Directory(file.path));
    final s = Store(b);
    s.set('rank', 3);
    expect(s.flush(), isFalse);
    expect(s.saveFailed.value, isTrue);
    expect(s.integer('rank'), 3);
    file.deleteSync();
    expect(s.flush(), isTrue);
    expect(s.saveFailed.value, isFalse);
    expect(Store(b).integer('rank'), 3);
  });
  test('A2 restore of invalid memory', () async {
    final backend = MemoryBackend('{"v":2,"rank":4,"set":{"lang":"id"}}');
    final app = await App.boot(backend: backend, clock: () => start);
    for (final bad in [
      {
        'mem': {
          'apple': ['bad', 0, 2, 0, 0, 1],
        },
      },
      {
        'realms': {
          'es': {
            'law': {
              '1': [1, 0, 1, 0, 0, 1, 'bad'],
            },
          },
        },
      },
      {
        'realms': {
          'de': {
            'game': {
              'jobs': [1],
            },
          },
        },
      },
      {
        'game': {
          'pf': {
            'hr': [1],
          },
        },
      },
      {
        'log': {
          '20260101': [1, 'bad', 3, 4],
        },
      },
      {
        'ev': [{}],
      },
      {
        'set': {
          'via': {'fr': 1},
        },
      },
    ]) {
      final data = {
        'v': 2,
        'set': {'lang': 'id'},
        ...bad,
      };
      expect(Store.fromBackup(jsonEncode(data)), isNull);
      expect(await app.restore(data), isFalse);
      expect(app.engine.rank, 4);
    }
    expect((await App.boot(backend: backend, clock: () => start)).engine.rank, 4);
  });
  test('A2 failed import cannot switch engines, decks, settings or overwrite pending edits', () async {
    final backend = FailingBackend('{"v":2,"rank":4,"set":{"lang":"id"}}');
    final app = await App.boot(backend: backend, clock: () => start);
    final deck = app.deck;
    app.put('hp', 0);
    expect(
      await app.restore({
        'v': 2,
        'set': {'realm': 'de', 'lang': 'fr'},
      }),
      isFalse,
    );
    expect(app.deck, same(deck));
    expect(app.realm, 'en');
    expect(app.langCode, 'id');
    expect(app.engine.rank, 4);
    expect(app.buzzOn, false);
    expect(jsonDecode(backend.text!)['rank'], 4);
    backend.blocked = false;
    expect(app.root.flush(), isTrue);
    expect(jsonDecode(backend.text!)['set']['hp'], 0);
  });
  test('A3 erase all from two kingdoms', () async {
    for (final realm in ['en', 'de']) {
      final backend = MemoryBackend(
        jsonEncode({
          'v': 2,
          'rank': 3,
          'set': {
            'realm': realm,
            'dn': 2,
            'avatar': 'female',
            'wd': {Engine.dayKey(start): 10},
          },
          'realms': {
            'de': {'rank': 2},
            'es': {'rank': 4},
          },
        }),
      );
      final app = await App.boot(backend: backend, clock: () => start);
      expect(await app.resetProgress(), true);
      final reboot = await App.boot(backend: backend, clock: () => start);
      for (final k in Kingdom.all) {
        expect(reboot.standing(k.code).rank, 0);
      }
      expect(reboot.engine.streak, 0);
      expect(reboot.realm, realm);
      expect(reboot.avatar, Avatar.female);
      expect(reboot.donations, 2);
      HomeWidget.apply(reboot, [
        for (int j = 0; j < 10; j++) {'k': realm, 'id': 'old', 'ok': true, 't': start},
      ]);
      expect(reboot.engine.streak, 0);
      reboot.root.flush();
    }
  });
  test('A3 resetting one kingdom preserves other progress and shared widget days', () async {
    final dir = Directory.systemTemp.createTempSync('verbarium-reset-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final backend = FileBackend(dir);
    for (final realm in ['de', 'en']) {
      backend.save(
        jsonEncode({
          'v': 2,
          'rank': 3,
          'set': {
            'realm': realm,
            'wd': {Engine.dayKey(start): 10},
          },
          'realms': {
            'de': {'rank': 2},
            'es': {'rank': 4},
          },
        }),
      );
      final app = await App.boot(backend: backend, clock: () => start);
      expect(await app.resetRealm(), true);
      final reopened = await App.boot(backend: backend, clock: () => start);
      expect(reopened.engine.rank, 0);
      expect(reopened.standing('es').rank, 4);
      expect(reopened.standing('en').rank, realm == 'en' ? 0 : 3);
      expect(reopened.standing('de').rank, realm == 'de' ? 0 : 2);
      expect(reopened.engine.streak, 1);
      expect(await reopened.resetProgress(), true);
      File('${dir.path}/state.json').writeAsBytesSync([0xff]);
      final fallback = await App.boot(backend: backend, clock: () => start);
      expect(fallback.engine.streak, 0);
      for (final k in Kingdom.all) {
        expect(fallback.standing(k.code).rank, 0);
      }
    }
  });
  test('A4 delayed widget import', () async {
    final s = Store(MemoryBackend());
    final d = await Deck.load('toefl');
    int now = start;
    final e = Engine(s, d, clock: () => now);
    final g = Game(s, e);
    final w = d.words.first;
    e.answer(w, Grade.clean);
    e.answer(w, Grade.clean);
    final before = e.mem(w)!.reps;
    now += 4 * Engine.day;
    HomeWidget.applyTo(
      root: s,
      realm: 'en',
      deck: d,
      engine: e,
      game: g,
      answers: [
        for (final day in [3, 1, 2]) {'k': 'en', 'id': w.id, 'ok': true, 't': start + day * Engine.day},
      ],
    );
    final after = e.mem(w)!.reps;
    final last = e.mem(w)!.last;
    e.answer(w, Grade.wrong);
    expect(after - before, 3);
    expect(last, now - Engine.day);
    expect(e.lastCounted, true);
    expect(e.mem(w)!.lapses, 1);
    HomeWidget.applyTo(
      root: s,
      realm: 'en',
      deck: d,
      engine: e,
      game: g,
      answers: [
        {'k': 'en', 'id': w.id, 'ok': true, 't': start},
      ],
    );
    expect(e.mem(w)!.last, now);
    expect(e.mem(w)!.reps, after + 1);
    s.flush();
  });
  test('A5 streak earned only via widget for 60 days', () async {
    int now = start;
    final s = Store(MemoryBackend()), d = await Deck.load('toefl');
    final e = Engine(s, d, clock: () => now);
    final g = Game(s, e), w = d.words.first;
    e.answer(w, Grade.clean, count: false);
    e.answer(w, Grade.clean, count: false);
    for (int i = 0; i < 60; i++) {
      now += Engine.day;
      HomeWidget.applyTo(
        root: s,
        realm: 'en',
        deck: d,
        engine: e,
        game: g,
        answers: [
          for (int j = 0; j < 10; j++) {'k': 'en', 'id': w.id, 'ok': true, 't': now + j},
        ],
      );
    }
    expect(e.streak, 60);
    expect(Engine(s.realm('es'), d, clock: () => now).streak, 60);
    s.flush();
  });
  test('A6 English examples after changing kingdoms', () async {
    final app = await App.boot(backend: MemoryBackend('{"v":2,"set":{"lang":"id","realm":"en"}}'), clock: () => start);
    for (final code in ['es', 'fr', 'de', 'pt']) {
      await app.chooseRealm(code);
      final mixed = app.deck.words.where((w) => w.variant(1).sentence != w.sentence).toList();
      expect(mixed, isEmpty, reason: code);
      expect(app.deck.words.first.trans, isNotEmpty);
    }
    await app.chooseRealm('en');
    expect(app.deck.words.where((w) => w.trans.isNotEmpty), isEmpty);
    expect(app.deck.byId['abscond']!.variant(1).sentence, isNot(app.deck.byId['abscond']!.sentence));
    app.root.flush();
  });
  test('W1 pending files survive write failures and receipts survive a crash before deletion', () async {
    final dir = Directory.systemTemp.createTempSync('verbarium-widget-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final backend = FailingBackend('{"v":2,"set":{"lang":"id"}}');
    final app = await App.boot(backend: backend, clock: () => start);
    final w = app.deck.words.first;
    app.engine.answer(w, Grade.clean);
    final line = jsonEncode({'k': 'en', 'id': w.id, 'ok': true, 't': start});
    File('${dir.path}/answers.taken').writeAsStringSync(line);
    File('${dir.path}/answers.jsonl').writeAsStringSync(line);
    expect(await HomeWidget.drain(app, dir), false);
    expect(dir.listSync(), hasLength(2));
    expect(app.game.xp, HomeWidget.xpFor(w));
    expect(await HomeWidget.drain(app, dir), false);
    expect(app.game.xp, HomeWidget.xpFor(w));
    backend.blocked = false;
    expect(await HomeWidget.drain(app, dir), true);
    expect(app.game.xp, 2 * HomeWidget.xpFor(w));
    expect(dir.listSync(), isEmpty);
    final receipt = app.root.data['widgetBatch'];
    File('${dir.path}/$receipt').writeAsStringSync(line);
    final reboot = await App.boot(backend: backend, clock: () => start);
    expect(await HomeWidget.drain(reboot, dir), true);
    expect(reboot.game.xp, 2 * HomeWidget.xpFor(w));
    expect(reboot.root.widgetDays()[Engine.dayKey(start)], 2);
    expect(dir.listSync(), isEmpty);
  });
  test('controls: five kingdoms, law, vocabulary and word acceptance', () async {
    for (final code in ['toefl', 'ielts', 'es', 'fr', 'de', 'pt']) {
      final en = ['toefl', 'ielts'].contains(code);
      final d = en ? await Deck.load(code) : await Deck.loadRealm(code);
      final laws = await LawBook.load(en ? 'en' : code);
      var bad = 0;
      for (final w in d.words) {
        final v = w.variant(1);
        if (!w.accepts(w.answer(code == 'ielts')) || !v.accepts(v.answer(code == 'ielts'))) bad++;
      }
      expect(d.words.length, d.byId.length);
      expect(bad, 0);
      expect(laws.decrees, isNotEmpty);
    }
  });
  test('controls: all illustrated jobs and arena sizing', () {
    for (final (stageW, stageH, big) in [
      (300.0, 145.0, false),
      (264.0, 112.0, false),
      (334.0, 132.0, true),
      (334.0, 194.0, true),
    ]) {
      int samples = 0, physical = 0;
      double maxError = 0, maxOver = 0;
      final hit = (Dur.windup + Dur.out + Dur.hold).inMicroseconds / Dur.swing.inMicroseconds;
      for (final job in Jobs.all) {
        final style = FightingStyle.of(job.garb), art = CombatArt.of(job.id);
        if (style.ranged) continue;
        for (final avatar in Avatar.values) {
          physical++;
          final sprite = avatar.sprite(job.id);
          final limit = math.min((stageH - 10) / (1.125 * (1 + style.headroom)), stageW * .42);

          final foe = math.min(stageH - 7, stageW * (big ? .51 : .42));
          final enemy = Offset(stageW - (big ? 0.0 : 10.0) - foe * .54, stageH - 4);
          final sp = CombatSpacing(
            art: art,
            style: style,
            sprite: sprite,
            origin: Offset(18, stageH - 6),
            width: limit,
            enemy: enemy,
            foeSize: foe,
          );
          final w = sp.width, h = w * 1.125;

          maxOver = math.max(maxOver, sp.target.dx - enemy.dx);
          final pose = MeleePose.sample(art: art, style: style, sprite: sprite, time: hit, stride: sp.stride / h);
          final error = (Offset(18 + w / 2 + sp.stride, stageH - 6 - h) + pose.tip * h - sp.target).distance;
          maxError = math.max(error, maxError);
          double hi = 0, lo = 0;
          for (int i = 0; i <= 120; i++) {
            final t = i / 120;
            final p = MeleePose.sample(art: art, style: style, sprite: sprite, time: t, stride: sp.stride / h);
            final local = p.tip.dy + BattleFrame(style, t, art: art).offset(sp.stride / h, 1 / 1.125).dy;
            if (local < hi) hi = local;
            if (local > lo) lo = local;
            samples++;
          }
          final y = stageH - 6 - h + h * hi;
          expect(y, greaterThanOrEqualTo(0), reason: sprite);
          expect(lo, lessThanOrEqualTo(1), reason: sprite);
        }
      }
      expect(samples, physical * 121);
      expect(physical, greaterThanOrEqualTo(62));
      expect(maxError, lessThan(.001));
      expect(maxOver, lessThan(.001), reason: '$stageW x $stageH');
    }
  });
}
