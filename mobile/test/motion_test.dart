// The app keeps one tempo: every timing of the screens is a token in Dur (lib/ui/theme.dart), so a change of pace is
// made in one place, and a movement made with Dur.of honours calm motion. A clock of the game (a trial's seconds) is
// not motion and says so on its line.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/engine/jobs.dart';
import 'package:verbarium/ui/fx.dart';
import 'package:verbarium/ui/pixel.dart';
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

  Widget host(Widget child, {bool calm = false, Pal pal = Pal.day, Avatar avatar = Avatar.male}) => MaterialApp(
    home: Look(
      pal: pal,
      avatar: avatar,
      rank: 2,
      calm: calm,
      child: Material(child: Center(child: child)),
    ),
  );

  testWidgets('a number counts up to its new value, and with calm motion is simply there', (tester) async {
    await tester.pumpWidget(host(const Odometer(120, from: 0, style: TextStyle(fontSize: 20))));
    await tester.pump(Dur.count ~/ 3);
    final mid = int.parse((tester.widget<Text>(find.byType(Text)).data)!);
    expect(mid, inExclusiveRange(0, 120));
    await tester.pump(Dur.count);
    expect(find.text('120'), findsOneWidget);

    await tester.pumpWidget(host(const Odometer(80, from: 0, style: TextStyle(fontSize: 20)), calm: true));
    await tester.pump();
    expect(find.text('80'), findsOneWidget);
    // screen readers hear the value, not the count
    expect(find.bySemanticsLabel('80'), findsOneWidget);
  });

  testWidgets('candlelight is drawn only at night, and never with calm motion', (tester) async {
    await tester.pumpWidget(host(const SizedBox(width: 200, height: 200, child: CandleLight())));
    expect(find.byType(DecoratedBox), findsNothing);
    await tester.pumpWidget(host(const SizedBox(width: 200, height: 200, child: CandleLight()), pal: Pal.night));
    expect(find.byType(DecoratedBox), findsOneWidget);
    await tester.pumpWidget(
      host(const SizedBox(width: 200, height: 200, child: CandleLight()), pal: Pal.night, calm: true),
    );
    expect(tester.hasRunningAnimations, isFalse);
  });

  test('joints retain their lengths at a fold, at full extension and beyond reach', () {
    const pivot = Offset(.07, .26);
    for (final (upper, lower) in [(.151, .169), (.22, .215), (.16, .16)]) {
      for (final reverse in [false, true]) {
        for (final distance in [0.0, .005, .06, .16, .31, .42, 2.0]) {
          for (final rotation in [-2.4, -.7, 0.0, .8, 2.7]) {
            final target = pivot + Offset.fromDirection(rotation, distance);
            final chain = JointChain(pivot, target, upper, lower, reverse: reverse);
            expect((chain.root - chain.hinge).distance, closeTo(upper, 1e-7));
            expect((chain.end - chain.hinge).distance, closeTo(lower, 1e-7));
            expect(
              (chain.root - chain.end).distance,
              closeTo(distance.clamp((upper - lower).abs(), upper + lower), 1e-7),
            );
          }
        }
      }
    }
  });

  test('a grounded lunge keeps a toe or the front sole fixed in stage space', () {
    const stride = .23, height = 180.0;
    for (final job in Jobs.all) {
      final style = FightingStyle.of(job.garb);
      final art = CombatArt.of(job.id);
      for (var i = 0; i <= 120; i++) {
        final frame = BattleFrame(style, i / 120, art: art);
        final feet = Footwork.step(frame, stride, height: height);
        if (style.ranged || art.planted || i == 0 || i == 120) {
          expect(feet, same(Footwork.planted), reason: job.id);
          continue;
        }
        if (frame.airborne) continue;
        final stage = frame.offset(stride, 1 / 1.125);
        expect(stage.dy, 0, reason: job.id);
        const toe = Offset(.065, .068);
        final pivot = Offset.fromDirection(toe.direction + feet.rearRoll, toe.distance);
        final rearSlip = (stage + feet.rear + pivot - toe).distance;
        final frontSlip = (stage + feet.front - const Offset(stride + .028, 0)).distance;
        expect(math.min(rearSlip, frontSlip), lessThan(1e-7), reason: '${job.id} at $i');
      }
    }
  });

  test('the pelvis stays within both leg spans on takeoff, landing and recovery', () {
    for (final (style, art, stride) in [
      (FightingStyle.sword, CombatArt.blade, .23),
      (FightingStyle.sword, CombatArt.champion, .31),
      (FightingStyle.spear, CombatArt.guardian, .23),
    ]) {
      for (var i = 0; i <= 120; i++) {
        final frame = BattleFrame(style, i / 120, art: art);
        final feet = Footwork.step(frame, stride, height: 180);
        for (final shift in [-.055, .0, .075]) {
          final pelvis = feet.support(Offset(shift, -.02));
          expect(pelvis.dx, shift);
          expect((const Offset(.074, .404) + feet.front - pelvis).distance, lessThan(.435));
          expect((const Offset(-.072, .404) + feet.rear - pelvis).distance, lessThan(.435));
        }
      }
    }
  });

  test('a hit drives the upper body back without sliding either boot', () {
    for (final size in [70.0, 160.0, 230.0]) {
      for (final t in [.03, .18, .55, .9]) {
        final frame = BattleFrame(FightingStyle.sword, t, hurt: true, art: CombatArt.blade);
        final height = size * 1.125;
        final feet = Footwork.step(frame, 0, height: height);
        final shift = frame.offset(0, size);
        expect((shift + feet.front * height).distance, lessThan(1e-7));
        expect((shift + feet.rear * height).distance, lessThan(1e-7));
      }
    }
  });

  test('a planted foot and the torso lead the hand before a heavy blow', () {
    final ready = (Dur.windup + Dur.out).inMicroseconds / Dur.swing.inMicroseconds;
    final pose = BattleFrame(FightingStyle.mace, ready, art: CombatArt.ironclad);
    expect(pose.transfer, greaterThan(pose.drive));
    expect(pose.offset(120, 88), Offset.zero);
    for (final job in Jobs.all) {
      final style = FightingStyle.of(job.garb);
      final art = CombatArt.of(job.id);
      final rest = BattleFrame(style, 1, art: art);
      expect(rest.load, 0);
      expect(rest.transfer, 0);
      final hurt = BattleFrame(style, .2, art: art, hurt: true);
      expect(hurt.transfer, 0);
      expect(hurt.load, 0);
    }
  });

  test('each weapon lands on the hit cue and recovers before the next card', () {
    expect(Jobs.all.map((job) => FightingStyle.of(job.garb)).toSet(), containsAll(FightingStyle.values));
    expect(Dur.swing, lessThan(Dur.readQuick));
    final contact = (Dur.windup + Dur.out + Dur.hold).inMicroseconds / Dur.swing.inMicroseconds;
    for (final style in FightingStyle.values) {
      Offset at(double t) => BattleFrame(style, t).offset(120, 88);
      expect(at(0), Offset.zero);
      expect(at(contact).dx, closeTo(style.ranged ? 0 : 120, .001));
      expect(at(contact).dy, closeTo(0, .001));
      expect(at(1), Offset.zero);
      expect(BattleFrame(style, .2, hurt: true).offset(120, 88).dx, isNegative);
      expect(BattleFrame(style, 1, hurt: true).offset(120, 88), Offset.zero);
    }
  });

  test('every job has a distinct challenge and a strike that returns to rest', () {
    expect(CombatArt.values.map((a) => a.name), unorderedEquals(Jobs.all.map((job) => job.id)));
    final signatures = <(double, double, double)>{};
    final contact = (Dur.windup + Dur.out + Dur.hold).inMicroseconds / Dur.swing.inMicroseconds;
    for (final job in Jobs.all) {
      final art = CombatArt.of(job.id);
      expect(art.name, job.id);
      expect(signatures.add((art.pivot, art.delay, art.pitch)), isTrue, reason: job.id);
      expect(art.challenge(0), (0.0, 0.0));
      expect(art.challenge(1), (0.0, 0.0));
      final style = FightingStyle.of(job.garb);
      BattleFrame frame(double t) => BattleFrame(style, t, art: art);
      expect(frame(contact).drive, closeTo(1, .001));
      expect(frame(contact).offset(120, 88).dx, closeTo(style.ranged || art.planted ? 0 : 120, .001));
      expect(frame(1).offset(120, 88), Offset.zero);
      expect(frame(1).drive, 0);
    }
  });

  test('lunges pivot on the rear toe and land the front foot before contact', () {
    const toe = Offset(.065, .068);
    for (final job in Jobs.all) {
      final style = FightingStyle.of(job.garb);
      final art = CombatArt.of(job.id);
      if (!style.lunges || art.planted) continue;
      for (final distance in [.045, .15]) {
        Offset? landing;
        for (var i = 0; i <= 120; i++) {
          final frame = BattleFrame(style, i / 120, art: art);
          final stage = frame.offset(distance, 1 / 1.125);
          final feet = Footwork.step(frame, distance, height: 180);
          final pivot = Offset.fromDirection(toe.direction + feet.rearRoll, toe.distance);
          final why = '${job.id} at $i';
          expect(stage.dy, 0, reason: why);
          expect((stage + feet.rear + pivot - toe).distance, lessThan(1e-7), reason: why);
          if (frame.contact >= .65 && frame.recovery < .25) {
            final boot = stage + feet.front;
            landing ??= boot;
            expect(boot.dy, closeTo(0, 1e-7), reason: why);
            expect(boot.dx, greaterThan(distance), reason: why);
            expect((boot - landing).distance, lessThan(1e-7), reason: why);
          }
        }
      }
    }
  });

  test('swords, spears and daggers clear the floor and extend without locking the elbow', () {
    for (final job in Jobs.all) {
      final style = FightingStyle.of(job.garb);
      if (!style.lunges) continue;
      final art = CombatArt.of(job.id);
      for (final avatar in Avatar.values) {
        final sprite = avatar.sprite(job.id);
        final spacing = CombatSpacing(
          art: art,
          style: style,
          sprite: sprite,
          origin: const Offset(0, 200),
          width: 160,
          enemy: const Offset(410, 202),
          foeSize: 170,
        );
        MeleePose at(double t) =>
            MeleePose.sample(art: art, style: style, sprite: sprite, time: t, stride: spacing.stride / 180);
        for (var i = 0; i <= 120; i++) {
          final pose = at(i / 120);
          expect(pose.tip.dy, lessThanOrEqualTo(1), reason: '$sprite at $i');
        }
        final guard = at(Dur.windup.inMicroseconds / Dur.swing.inMicroseconds);
        final hit = at((Dur.windup + Dur.out + Dur.hold).inMicroseconds / Dur.swing.inMicroseconds);
        final reach = hit.grip - hit.arm.root;
        expect(reach.distance, inExclusiveRange(.275, .319), reason: sprite);
        expect(reach.dx - (guard.grip - guard.arm.root).dx, greaterThan(.075), reason: sprite);
        if (style == FightingStyle.spear || art == CombatArt.duelist || art == CombatArt.assassin) {
          final mid = at(
            (Dur.windup.inMicroseconds + .5 * (Dur.out + Dur.hold).inMicroseconds) / Dur.swing.inMicroseconds,
          );
          expect((mid.tip - mid.grip).direction, closeTo((hit.tip - hit.grip).direction, 1e-6), reason: sprite);
          expect(hit.tip.dx, greaterThan(mid.tip.dx), reason: sprite);
        }
      }
    }
  });

  test('melee grips keep the bones and the weapon rigid through the entire stroke', () {
    for (final job in Jobs.all) {
      final style = FightingStyle.of(job.garb);
      if (style.ranged) continue;
      for (final avatar in Avatar.values) {
        final sprite = avatar.sprite(job.id);
        MeleePose at(double time) =>
            MeleePose.sample(art: CombatArt.of(job.id), style: style, sprite: sprite, time: time, stride: .23);
        final rest = at(0);
        final length = (rest.tip - rest.grip).distance;
        var last = rest;
        for (var i = 1; i <= 120; i++) {
          final pose = at(i / 120);
          final arm = pose.arm;
          final why = '$sprite at $i';
          expect((arm.root - arm.hinge).distance, closeTo(.151, 1e-7), reason: why);
          expect((arm.hinge - pose.grip).distance, closeTo(.169, 1e-7), reason: why);
          expect((pose.tip - pose.grip).distance, closeTo(length, 1e-7), reason: why);
          expect((pose.turn - last.turn).abs(), lessThan(.16), reason: why);
          expect((arm.hinge - last.arm.hinge).distance, lessThan(.05), reason: why);
          last = pose;
        }
        expect((last.grip - rest.grip).distance, lessThan(1e-7), reason: sprite);
        expect((last.tip - rest.tip).distance, lessThan(1e-7), reason: sprite);
      }
    }
  });

  test('swords lift before the advance, then cut down or align for a thrust', () {
    const style = FightingStyle.sword;
    final ready = Dur.windup.inMicroseconds / Dur.swing.inMicroseconds;
    final hit = (Dur.windup + Dur.out + Dur.hold).inMicroseconds / Dur.swing.inMicroseconds;
    for (final job in Jobs.all.where((j) => FightingStyle.of(j.garb) == style)) {
      final art = CombatArt.of(job.id);
      for (final avatar in Avatar.values) {
        final sprite = avatar.sprite(job.id);
        MeleePose at(double t) => MeleePose.sample(art: art, style: style, sprite: sprite, time: t, stride: .132);
        final rest = at(0), guard = at(ready), contact = at(hit);
        expect(guard.grip.dy, lessThan(rest.grip.dy - .018), reason: sprite);
        expect(guard.tip.dy, lessThan(guard.grip.dy), reason: sprite);
        if (rest.tip.dy > rest.grip.dy) {
          // The old low guard used to go straight from the floor into an upstroke.
          expect(at(ready * .5).tip.dy, lessThan(rest.tip.dy - .15), reason: sprite);
          expect(guard.tip.dy, lessThan(.18), reason: sprite);
        }
        for (var i = 0; i <= 120; i++) {
          expect(at(i / 120).tip.dy, greaterThanOrEqualTo(-style.headroom), reason: '$sprite at $i');
        }
        if (art == CombatArt.duelist) continue;
        expect(guard.tip.dy, lessThan(.03), reason: sprite);
        expect(contact.tip.dy, greaterThan(guard.tip.dy + .35), reason: sprite);
        for (final t in [hit - .03, hit, hit + .03]) {
          final before = at(t - .015), after = at(t + .015);
          expect(after.grip.dy, greaterThan(before.grip.dy), reason: sprite);
          expect(after.tip.dy, greaterThan(before.tip.dy), reason: sprite);
        }
      }
    }
  });

  test('a dagger travels with the forearm through the cut', () {
    const style = FightingStyle.dagger;
    final ready = Dur.windup.inMicroseconds / Dur.swing.inMicroseconds;
    final hit = (Dur.windup + Dur.out + Dur.hold).inMicroseconds / Dur.swing.inMicroseconds;
    for (final job in Jobs.all.where((j) => FightingStyle.of(j.garb) == style)) {
      final art = CombatArt.of(job.id);
      for (final avatar in Avatar.values) {
        final sprite = avatar.sprite(job.id);
        MeleePose at(double t) => MeleePose.sample(art: art, style: style, sprite: sprite, time: t, stride: .15);
        for (var i = 0; i <= 40; i++) {
          final pose = at(ready + (hit - ready) * i / 40);
          final blade = pose.tip - pose.grip;
          final forearm = pose.grip - pose.arm.hinge;
          expect((blade.direction - forearm.direction).abs(), lessThan(.65), reason: '$sprite at $i');
        }
        final arm = at(hit).arm;
        expect((arm.end - arm.root).distance, lessThan(.31), reason: sprite);
      }
    }
  });

  test('both sword guards cut down through contact, heavy weapons keep their arcs and thrusts stay level', () {
    final cue = (Dur.windup + Dur.out + Dur.hold).inMicroseconds / Dur.swing.inMicroseconds;
    double angle(String sprite, double time) {
      final id = sprite.replaceFirst('f-', '');
      final pose = MeleePose.sample(
        art: CombatArt.of(id),
        style: FightingStyle.of(Jobs.byId(id).garb),
        sprite: sprite,
        time: time,
        stride: .16,
      );
      return (pose.tip - pose.grip).direction;
    }

    for (final sprite in ['blade', 'berserker', 'f-blade', 'f-berserker']) {
      final direction = sprite == 'f-berserker' ? -1 : 1;
      final hit = angle(sprite, cue);
      expect((hit - angle(sprite, cue - .03)) * direction, isPositive);
      expect((angle(sprite, cue + .03) - hit) * direction, isPositive);
    }
    for (final sprite in ['guardian', 'f-guardian', 'duelist', 'f-duelist']) {
      expect(angle(sprite, cue + .05), closeTo(angle(sprite, cue - .05), 1e-6), reason: sprite);
    }
  });

  test('a leaping attack returns on foot after landing', () {
    for (final job in Jobs.all) {
      final style = FightingStyle.of(job.garb);
      final art = CombatArt.of(job.id);
      if (!art.leaps || style.ranged) continue;
      for (final t in [.63, .72, .83, .95]) {
        final frame = BattleFrame(style, t, art: art);
        expect(frame.offset(35, 145).dy, 0, reason: job.id);
      }
    }
  });

  test('both Berserker grips land with a short grounded step and a continuous swing', () {
    const art = CombatArt.berserker;
    for (final avatar in Avatar.values) {
      final spacing = CombatSpacing(
        art: art,
        style: FightingStyle.mace,
        sprite: avatar.sprite(art.name),
        origin: const Offset(0, 200),
        width: 160,
        enemy: const Offset(410, 202),
        foeSize: 170,
      );
      expect(spacing.stride, inExclusiveRange(0, 30));
      double previous = 0;
      for (var i = 0; i <= 120; i++) {
        final frame = BattleFrame(FightingStyle.mace, i / 120, art: art);
        expect(frame.offset(spacing.stride, 160).dy, 0);
        expect((frame.drive - previous).abs(), lessThan(.05));
        previous = frame.drive;
      }
    }
  });

  test('all casters charge at the held object and detach before the hit cue', () {
    final jobs = Jobs.all.where((j) => [FightingStyle.staff, FightingStyle.book].contains(FightingStyle.of(j.garb)));
    for (final job in jobs) {
      final art = CombatArt.of(job.id);
      final style = FightingStyle.of(job.garb);
      for (final avatar in Avatar.values) {
        final sprite = avatar.sprite(job.id);
        SpellCast at(double time) => SpellCast(sprite, BattleFrame(style, time, art: art));
        SpellCast contact(double phase) =>
            at((Dur.windup.inMicroseconds + phase * (Dur.out + Dur.hold).inMicroseconds) / Dur.swing.inMicroseconds);
        expect((contact(0).focus - at(0).focus).distance, greaterThan(.005), reason: sprite);
        expect(contact(.1).flight, 0, reason: sprite);
        expect(contact(.1).origin, contact(.1).focus, reason: sprite);
        expect(contact(.5).flight, inExclusiveRange(0, 1), reason: sprite);
        expect(contact(.5).origin, contact(1).origin, reason: sprite);
        expect(contact(1).flight, closeTo(1, 1e-6), reason: sprite);
        expect((at(1).focus - at(0).focus).distance, lessThan(1e-6), reason: sprite);
        var previous = contact(0);
        for (var i = 1; i <= 60; i++) {
          final cast = contact(i / 60);
          expect(cast.flight, greaterThanOrEqualTo(previous.flight), reason: sprite);
          expect((cast.origin - previous.origin).distance, lessThan(.018), reason: sprite);
          previous = cast;
        }
      }
    }
  });

  test('archers draw before release and reach the target on the hit cue', () {
    for (final job in Jobs.all.where((job) => FightingStyle.of(job.garb) == FightingStyle.bow)) {
      BattleFrame at(double contact) => BattleFrame(
        FightingStyle.bow,
        (Dur.windup.inMicroseconds + contact * (Dur.out + Dur.hold).inMicroseconds) / Dur.swing.inMicroseconds,
        art: CombatArt.of(job.id),
      );
      expect(at(0).stringPull, closeTo(1, .001));
      expect(at(.12).stringPull, inExclusiveRange(0, 1));
      expect(at(.12).arrowFlight, 0);
      expect(at(.5).stringPull, 0);
      expect(at(.5).arrowFlight, inExclusiveRange(0, 1));
      expect(at(1).arrowFlight, closeTo(1, .001));
    }
  });

  test('Bulwark braces in place while Guardian steps into the thrust', () {
    Offset step(CombatArt art) => BattleFrame(FightingStyle.spear, .49, art: art).offset(100, 100);
    expect(step(CombatArt.bulwark), Offset.zero);
    expect(step(CombatArt.guardian).dx, isPositive);
    expect(step(CombatArt.guardian).dy, 0);
  });

  test('fighters share a contact point even across a wide arena', () {
    final cue = (Dur.windup + Dur.out + Dur.hold).inMicroseconds / Dur.swing.inMicroseconds;
    for (final avatar in Avatar.values) {
      for (final job in Jobs.all) {
        final art = CombatArt.of(job.id);
        final style = FightingStyle.of(job.garb);
        for (final width in [95.0, 155.0]) {
          const enemy = Offset(410, 180);
          final spacing = CombatSpacing(
            art: art,
            style: style,
            sprite: avatar.sprite(job.id),
            origin: const Offset(18, 178),
            width: width,
            enemy: enemy,
            foeSize: 165,
          );
          BattleFrame frame(double t) => BattleFrame(style, t, art: art);
          expect(spacing.foeOffset(frame(0)), Offset.zero);
          expect(spacing.foeOffset(frame(1)), Offset.zero);
          expect(spacing.stride == 0, style.ranged || art.planted, reason: job.id);
          expect(spacing.approach, greaterThanOrEqualTo(0));
          final foeAtHit = enemy + spacing.foeOffset(frame(cue));
          expect(foeAtHit.dx, closeTo(spacing.target.dx, .001), reason: job.id);
          expect(spacing.target.dy, inInclusiveRange(0, enemy.dy), reason: job.id);
          if (!style.ranged) {
            final h = width * 1.125;
            final pose = MeleePose.sample(
              art: art,
              style: style,
              sprite: avatar.sprite(job.id),
              time: cue,
              stride: spacing.stride / h,
            );
            final tip = Offset(18 + width / 2 + spacing.stride, 178 - h) + pose.tip * h;
            expect((tip - spacing.target).distance, lessThan(.001), reason: avatar.sprite(job.id));
          }
          expect(frame(cue + .035).drive, closeTo(1, .001));
        }
      }
    }
  });

  test('a heavy wind-up trails a quick cut and the release has no gap', () {
    final heavy = BattleFrame(FightingStyle.mace, .14, art: CombatArt.ironclad);
    final quick = BattleFrame(FightingStyle.dagger, .14, art: CombatArt.scout);
    expect(heavy.draw, lessThan(quick.draw));
    for (final job in Jobs.all) {
      final style = FightingStyle.of(job.garb);
      final art = CombatArt.of(job.id);
      for (final fps in [60, 120]) {
        final frames = (Dur.swing.inMicroseconds * fps / Duration.microsecondsPerSecond).ceil();
        for (var i = 0; i <= frames; i++) {
          final frame = BattleFrame(style, i / frames, art: art);
          if (frame.contact > 0 && frame.contact < 1) {
            expect(frame.draw + frame.drive, closeTo(1, .001), reason: job.id);
          }
        }
      }
    }
  });

  Future<List<int>?> pixels(WidgetTester tester, Key key) => tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    final frame = await boundary.toImage();
    final bytes = await frame.toByteData(format: ui.ImageByteFormat.rawRgba);
    frame.dispose();
    return bytes!.buffer.asUint8List();
  });

  test('staff and book affinities cover all schools and grow with job tier', () {
    final single = <SpellElement>{};
    for (final job in Jobs.all) {
      final style = FightingStyle.of(job.garb);
      final art = CombatArt.of(job.id);
      final elements = spellElements[art];
      if (style != FightingStyle.book && style != FightingStyle.staff) {
        expect(elements, isNull, reason: job.id);
        continue;
      }
      final count = switch (job.tier) {
        <= 3 => 1,
        4 || 5 => 2,
        _ => art == CombatArt.polymath ? 6 : 3,
      };
      expect(elements, hasLength(count), reason: job.id);
      expect(elements!.toSet(), hasLength(count), reason: job.id);
      if (count == 1) single.add(elements.single);
    }
    expect(single, unorderedEquals(SpellElement.values));
  });

  testWidgets('each elemental impact leaves a distinct afterimage and then clears', (tester) async {
    const key = ValueKey('impact');
    Future<List<int>> render(CombatArt art, double t) async {
      await tester.pumpWidget(
        host(
          RepaintBoundary(
            key: key,
            child: CustomPaint(size: const Size(120, 120), painter: SpellImpact(art, const Offset(60, 60), 96, t)),
          ),
        ),
      );
      return (await pixels(tester, key))!;
    }

    final images = <int>{};
    for (final art in spellElements.keys) {
      final data = await render(art, .68);
      expect(data.any((v) => v != 0), isTrue, reason: art.name);
      images.add(Object.hashAll(data));
    }
    expect(images, hasLength(spellElements.values.map((elements) => elements.join()).toSet().length));
    expect((await render(CombatArt.polymath, 1)).every((v) => v == 0), isTrue);
  });

  testWidgets('drawing a bow never drags the archer’s boots along with the string', (tester) async {
    const key = ValueKey('archer');
    final swing = AnimationController(vsync: tester, duration: Dur.swing);
    addTearDown(swing.dispose);
    for (final avatar in Avatar.values) {
      for (final job in Jobs.all.where((job) => FightingStyle.of(job.garb) == FightingStyle.bow)) {
        swing.value = 0;
        await tester.pumpWidget(
          host(
            RepaintBoundary(
              key: key,
              child: HeroSprite(jobId: job.id, garb: job.garb, battle: swing, pose: HeroPose.windup, size: 160),
            ),
            avatar: avatar,
          ),
        );
        final image = find.byType(Image);
        final provider = tester.widget<Image>(image).image;
        final context = tester.element(image);
        await tester.runAsync(() => precacheImage(provider, context));
        await tester.pump();
        final rest = (await pixels(tester, key))!;
        swing.value = Dur.windup.inMicroseconds / Dur.swing.inMicroseconds;
        await tester.pump();
        final drawn = (await pixels(tester, key))!;
        final feet = rest.length - 160 * 4 * 6;
        expect(drawn, isNot(equals(rest)));
        expect(drawn.sublist(feet), rest.sublist(feet), reason: avatar.sprite(job.id));
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('breathing moves the illustration above planted boots and stops with calm motion', (tester) async {
    const key = ValueKey('figure');
    final hero = HeroSprite(jobId: 'blade', garb: Jobs.byId('blade').garb, size: 160);
    Widget figure(bool calm) => host(
      RepaintBoundary(key: key, child: hero),
      calm: calm,
    );
    await tester.pumpWidget(figure(false));
    final image = find.byType(Image);
    final context = tester.element(image);
    final provider = tester.widget<Image>(image).image;
    await tester.runAsync(() => precacheImage(provider, context));
    await tester.pump();

    final first = (await pixels(tester, key))!;
    await tester.pump(Dur.breathing ~/ 8);
    final next = (await pixels(tester, key))!;
    expect(next, isNot(equals(first)));
    final feet = first.length - 160 * 4 * 6;
    expect(next.sublist(feet), first.sublist(feet));
    await tester.pumpWidget(figure(true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    final still = await pixels(tester, key);
    await tester.pump(Dur.breathing ~/ 4);
    expect(await pixels(tester, key), still);
  });

  test('a blow is drawn back and swung through: two poses of their own', () {
    expect(HeroPose.values, containsAll([HeroPose.windup, HeroPose.strike]));
    final garb = Jobs.byId('blade').garb;
    PixelArt art(HeroPose p) => heroArt(p, 0, weapon: 0, shield: 0, cloak: 0, garb: garb);
    final back = art(HeroPose.windup), through = art(HeroPose.strike);
    expect(back.grid, isNot(equals(through.grid)));
  });
}
