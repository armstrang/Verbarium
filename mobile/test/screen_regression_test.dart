import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/app/app.dart';
import 'package:verbarium/app/native.dart';
import 'package:verbarium/data/store.dart';
import 'package:verbarium/engine/engine.dart';
import 'package:verbarium/ui/root.dart';
import 'package:verbarium/ui/run.dart';
import 'package:verbarium/ui/theme.dart';

import 'screens_test.dart' as s;
import 'util.dart';

void main() {
  setUpAll(() async {
    App.phoneLanguage = () => 'id';
    Native.off = true;
    splashOn = false;
    await s.fonts();
  });
  Future<App> setup(WidgetTester t) async {
    s.phone(t);
    final app = await s.learner(t, rank: 2, stage: 0, share: .31, jobs: ['peasant', 'sentinel', 'guardian']);
    app.store.map('game')['fw'] = {'w': (Engine.studyStart(s.now) ~/ (7 * Engine.day)).toString(), 'f': 'p'};
    await t.pumpWidget(
      MaterialApp(
        builder: (c, child) => LookHost(child: child!),
        home: const RunScreen(kind: RunKind.sub, tier: 3),
      ),
    );
    await s.beat(t);
    return app;
  }

  testWidgets('A1b failed autosave shows retry and keeps the active screen', (t) async {
    s.phone(t, w: 360, h: 640);
    final backend = FailingBackend('{"v":2,"set":{"lang":"id","banner":"ielts","onb":1}}');
    final app = (await t.runAsync(() => App.boot(backend: backend, clock: () => s.now)))!;
    await t.pumpWidget(const VerbariumApp());
    await s.beat(t, 900);
    app.put('hp', 0);
    await t.pump(const Duration(milliseconds: 500));
    await t.pump();
    expect(find.text('Kemajuan belum tersimpan.'), findsOneWidget);
    backend.blocked = false;
    await t.tap(find.text('Coba lagi'));
    await s.beat(t);
    expect(find.text('Kemajuan belum tersimpan.'), findsNothing);
    expect(Store(backend).map('set')['hp'], 0);
    expect(find.text('Hari ini'), findsWidgets);
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('A7 Guardian can still win after three misses', (t) async {
    final app = await setup(t);
    expect(app.game.perk('subHp'), 1);
    for (int i = 0; i < 13; i++) {
      await s.answer(t, right: i >= 3);
      await s.beat(t, 300);
      await t.pump(const Duration(milliseconds: 1600));
      await s.beat(t);
    }
    expect(app.engine.stage, 1);
    expect(app.engine.subCooldown, 0);
    expect(app.store.list('ev').last['b'], 13);
    await t.pump(const Duration(seconds: 2));
  });
  testWidgets('A8 cannot flee after the tenth hit', (t) async {
    final app = await setup(t);
    for (int i = 0; i < 9; i++) {
      await s.answer(t);
      await s.beat(t, 1400);
    }
    await s.answer(t);
    await t.pump();
    await t.pump(const Duration(milliseconds: 150));
    await t.tap(find.byIcon(Icons.close).first);
    await t.pump();
    await s.beat(t, 1400);
    expect(find.text('Lari'), findsNothing);
    expect(app.engine.stage, 1);
    expect(app.engine.subCooldown, 0);
    expect(app.store.list('ev').where((item) => item['k'] == 'subfail'), isEmpty);
    expect(app.store.list('ev').where((item) => item['k'] == 'sub' && item['t'] == s.now), hasLength(1));
    await t.pump(const Duration(seconds: 2));
  });
}
