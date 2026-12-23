part of 'pixel.dart';

/// A single grounded step. The weapon hand moves in shoulder space, so the
/// torso can turn underneath it without changing the elbow's bend direction.
class _Lunge {
  final BattleFrame frame;
  final bool low, across;
  _Lunge(this.frame, this.low, this.across);

  CombatArt get art => frame.art!;
  bool get dagger => frame.style == FightingStyle.dagger;
  bool get point => frame.style == FightingStyle.spear || art.thrust;
  double get out => frame.contact;
  double get back => frame.recovery;
  double get ready => back == 0 ? frame.draw + frame.drive : 1 - _smooth((back - .58) / .42);
  double get balance => frame.load;
  double get push => frame.transfer;
  double get finish => sin(pi * _smooth(back / (dagger ? .38 : .52)));

  // Counter-rotate the head over the collar. The leading shoulder rolls
  // in after the hips and retracts before the weight leaves the front leg.
  bool get rising => low && dagger && !point;
  double get incline {
    final lean = dagger
        ? .145
        : point
        ? .13
        : .092;
    return .072 * balance + lean * push + (rising ? -.025 : .025) * finish;
  }

  double get sink {
    // Catch the weight on a bent knee, then stand into the rising cut.
    if (rising) return .055 * balance + .018 * push + .033 * sin(pi * _smooth(out));
    return (dagger ? .03 : .024) * balance + (dagger ? .036 : .035) * push;
  }

  double get sight {
    // The near-side Rogue starts with her chin raised away from the target.
    final focus = across && art == CombatArt.rogue
        ? .23
        : low || point
        ? .075
        : 0.0;
    return .088 * balance - .022 * push - .032 * finish + focus * ready;
  }

  double get coil => -.044 * balance + .072 * (push - frame.drive);
  double get drag => -.026 * sin(pi * out) + .017 * sin(pi * back);
  Offset get shoulder {
    final roll = _smooth(out / .86) * (1 - _smooth((back - .15) / .64));
    return Offset((across ? .056 : .021) * roll - .014 * balance, -.014 * roll + .01 * finish);
  }

  // Swing the arm about the shoulder. Elbow extension controls the radius
  // independently so the hand keeps travelling through the hit, even at
  // full reach. The blade trails the hand, then continues past the target.
  double get brake => dagger ? .16 : .23;
  double get start => .035 + art.delay * .16;
  double get fold => _smooth((back - brake) / (dagger ? .48 : .58));

  Offset _cut() {
    final (guard, attack, radius) = switch ((dagger, low)) {
      (false, true) => (-.155, .32 + .18 * art.pitch, .181),
      (false, false) => (.033, .31 + .23 * art.pitch, .169),
      (true, true) => (across ? 1.24 : .945, .25 + .21 * art.pitch, .211),
      (true, false) => (.19, .41 + .24 * art.pitch, .161),
    };
    final arc = _sweep(frame, start, dagger ? 1.42 : 1.62, brake);
    final angle = guard + (attack - guard) * arc;
    final opening = _smooth(out / .94);
    final reach = radius + ((dagger ? .312 : .324) - radius) * opening;
    final follow = Offset.fromDirection(angle, reach);
    final chamber = low ? const Offset(.162, .166) : const Offset(.176, .135);
    return Offset.lerp(follow, chamber, fold)!;
  }

  Offset wrist(Offset socket, Offset relaxed) {
    if (!point) {
      // Pick a vertical sword up by its grip before extending the arm.
      // Keep the tip clear on the return as the wrist settles onto the hilt.
      final clear = low && !dagger && back > 0 ? .046 * sin(pi * ready) : 0.0;
      return Offset.lerp(relaxed, socket + _cut(), ready)! - Offset(0, clear);
    }
    final (_, hit) = art.beats;
    final height = art.pitch * .054 - .45 * hit.lift;
    final guard = Offset(across ? .092 : .145, (frame.style == FightingStyle.sword ? .012 : .148) + height);
    final strike = Offset(.34, .098 + height);
    final delay = art.delay * .26;
    final t = _smooth((out - delay) / (1 - delay));
    final arc = Offset.lerp(guard, strike, t)! + Offset(0, -.052 * t * (1 - t));
    final withdraw = _smooth((back - .1) / (dagger ? .47 : .59));
    final held = Offset.lerp(arc + const Offset(-.012, .003) * _smooth(back / .1), const Offset(.175, .126), withdraw)!;
    final lift = low && !dagger ? .036 * sin(pi * ready) : 0.0;
    return Offset.lerp(relaxed, socket + held, ready)! - Offset(0, lift);
  }

  double rotation(Offset shaft, double idle) {
    final aim = art.pitch - shaft.direction;
    if (point) {
      // Lower the point before extending, keeping it on the attack line
      // as the elbow withdraws. Only then bring the shaft upright.
      final alignment = _smooth(out / .47);
      final chamber = aim + (low && dagger ? .18 : -.14);
      final angle = chamber + (aim - chamber) * alignment;
      final hold = back > 0 ? 1 - _smooth((back - .42) / .58) : ready;
      return idle * (1 - hold) + angle * hold;
    }
    // A sword hanging at rest is lifted to guard during anticipation.
    // Long blades need less tilt to clear the head. Both guards cut down.
    final (guard, contact) = switch ((dagger, low)) {
      (false, true) => (-.746 + (shaft.distance - .52) * 1.5, .08 + .29 * art.pitch),
      (false, false) => (-1.73, .115 + .45 * art.pitch),
      (true, true) => (.74, -.065 + .43 * art.pitch),
      (true, false) => (-1.14, .128 + .44 * art.pitch),
    };
    final arc = _sweep(frame, start + .095, dagger ? 1.31 : 1.57, brake);
    final angle = guard + (contact - guard) * arc - shaft.direction;
    final release = low && !dagger ? .36 : brake;
    final hold = back > 0 ? 1 - _smooth((back - release) / (1 - release)) : ready;
    return idle * (1 - hold) + angle * hold;
  }
}

/// Match the angular speed across impact even when the two phases have
/// different durations. Brake to a stop before folding the wrist back.
double _sweep(BattleFrame frame, double start, double slope, double duration) {
  final t = _unit((frame.contact - start) / (1 - start));
  final sweep = _smooth(t) - slope * t * t * (1 - t);
  final stop = _unit(frame.recovery / duration);
  final momentum =
      slope * duration * Dur.returnStep.inMicroseconds / ((1 - start) * (Dur.out + Dur.hold).inMicroseconds);
  return sweep + momentum * stop * (1 - .5 * stop);
}

/// A rigid weapon in the moving fighter's local frame, in body heights.
/// The same pose drives the texture, the edge trail and the Arena hit mark.
class MeleePose {
  final JointChain arm;
  final Offset tip;
  final double turn;
  Offset get grip => arm.end;
  const MeleePose._(this.arm, this.tip, this.turn);

  static Offset _guide(Offset shoulder, Offset wanted, _Stance stance) {
    final frame = stance.melee;
    if (frame == null) return wanted;
    if (stance.lunge case final lunge?) return lunge.wrist(shoulder, wanted);
    final art = frame.art!;
    final (_, beat) = art.beats;
    final point = art.thrust;
    final heavy = frame.style == FightingStyle.mace;
    final low = stance.farHand;
    // A thrust reaches past the shoulder. Leave the elbow slightly folded
    // for an edge strike so the hand can absorb the weight after contact.
    final (length, baseDrop, recoil) = switch ((point, heavy, low)) {
      (true, _, _) => (.349, .085, const Offset(-.033, 0)),
      (_, true, true) => (.300, .144, const Offset(-.014, -.026)),
      (_, true, false) => (.300, .113, const Offset(-.014, .021)),
      (_, false, true) => (.317, .144, const Offset(-.014, -.026)),
      _ => (.317, .113, const Offset(-.014, .021)),
    };
    final drop = baseDrop - beat.lift + art.pitch * .045;
    final aim = shoulder + Offset(sqrt(length * length - drop * drop), drop);
    final follow = sin(pi * _smooth(frame.recovery / (heavy ? .58 : .39)));
    return Offset.lerp(wanted, aim, frame.drive)! + recoil * follow;
  }

  static MeleePose _solve(_Skeleton bones, _Haft? haft, _Blade? blade) {
    final stance = bones.stance;
    final reverse = haft?.reverse ?? blade!.reverse;
    final sign = reverse ? -1.0 : 1.0;
    final rest = bones.local(haft != null ? Offset(haft.tipX, haft.tipY) : Offset(blade!.tipX, blade.tip));
    final shaft = rest - bones.local(bones.grip);
    final frame = stance.melee;
    var angle = sign * (haft == null ? stance.cut : stance.turn);
    if (stance.lunge case final lunge?) {
      angle = lunge.rotation(shaft, sign * stance.idleTurn);
    } else if (frame != null) {
      final art = frame.art!;
      final (load, _) = art.beats;
      final style = frame.style;
      final heavy = style == FightingStyle.mace;
      final point = art.thrust;
      final aim = art.pitch - shaft.direction;
      final wind = frame.draw + frame.drive;
      final restTurn = sign * stance.idleTurn;
      final recover = frame.recovery;
      if (point) {
        // Present the point first, then drive the grip down its line.
        // Withdraw the elbow before lifting the guard.
        final level = _smooth(frame.contact / .72);
        final high = reverse ? -.21 : (load.roll - aim).clamp(-.4, .23);
        final ready = aim + high;
        final lower = _smooth((recover - .32) / .68);
        final guard = ready + (aim - ready) * level;
        // Hold the shaft steady until the elbow has drawn it clear.
        angle = recover > 0 ? aim * (1 - lower) + restTurn * lower : guard * wind + restTurn;
      } else {
        // Hand leads steel. Retain angular velocity at the hit, with a
        // smooth deceleration into the follow-through, then recover guard.
        final delay = art.delay * .4 + (heavy ? .125 : .064);
        final duration = heavy ? .27 : .21;
        final sweep = _sweep(frame, delay, heavy ? .94 : .86, duration);
        final guard = reverse ? (stance.farHand ? .17 : -.13) : load.roll.clamp(-.36, .86);
        final reset = _smooth((recover - duration) / (1 - duration));
        final arc = guard + (aim - guard) * sweep;
        angle = recover > 0 ? arc * (1 - reset) + restTurn * reset : arc * wind + restTurn;
      }
    }
    final tip = bones.hand + Offset.fromDirection(shaft.direction + angle, shaft.distance);
    return MeleePose._(bones.arm, tip, angle);
  }

  /// Sample without decoding a sprite. Arena layout needs the hit point
  /// before the first frame, even if the image is still loading.
  factory MeleePose.sample({
    required CombatArt art,
    required FightingStyle style,
    required String sprite,
    required double time,
    required double stride,
  }) {
    final haft = _Haft.grips[sprite];
    final blade = _Blade.cuts[sprite];
    final aspect = haft?.aspect ?? blade!.aspect;
    final grip = haft == null ? Offset(blade!.x, blade.y) : Offset(haft.x, haft.y);
    final rig = _Rig(
      kAlwaysDismissedAnimation,
      kAlwaysDismissedAnimation,
      HeroPose.strike,
      style,
      1,
      sprite,
      art,
      kAlwaysDismissedAnimation,
      null,
      stride,
    );
    final bones = _Skeleton(rig.stanceAt(time), aspect, grip, null, null);
    return _solve(bones, haft, blade);
  }
}

/// Reconstruct a short strip of the actual tip path. Sampling in stage space
/// keeps a leaping cut attached to the edge even when a frame is skipped.
void _edgeTrail(Canvas canvas, _Rig rig, _Skin skin, MeleePose pose, Offset center, double h) {
  final now = rig.battle!.value;
  final frame = BattleFrame(rig.style, now, art: rig.art);
  if (frame.contact < .24 || frame.recovery > .32) return;
  final alpha = _smooth((frame.contact - .24) / .48) * (1 - _smooth(frame.recovery / .32));
  final shift = frame.offset(rig.stride, 1 / 1.125);
  final outer = Path(), inner = <Offset>[];
  final edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final count = rig.style == FightingStyle.spear || rig.art.thrust ? 3 : 6;
  Offset? last;
  for (int i = 0; i <= count; i++) {
    final v = i / count;
    final t = now - .095 * (1 - v);
    final bones = i == count ? null : _Skeleton(rig.stanceAt(t), skin.aspect, skin.grip, null, null);
    final past = bones == null ? pose : MeleePose._solve(bones, skin.haft, skin.blade);
    final delta = BattleFrame(rig.style, t, art: rig.art).offset(rig.stride, 1 / 1.125) - shift;
    final point = center + (past.tip + delta) * h;
    if (last == null) {
      outer.moveTo(point.dx, point.dy);
    } else {
      outer.lineTo(point.dx, point.dy);
      canvas.drawLine(
        last,
        point,
        edge
          ..color = Gilt.light.withValues(alpha: .73 * v * alpha)
          ..strokeWidth = h * .009 * v,
      );
    }
    inner.add(point + (past.grip - past.tip) * (.32 * v * h));
    last = point;
  }
  for (final p in inner.reversed) {
    outer.lineTo(p.dx, p.dy);
  }
  canvas.drawPath(outer..close(), Paint()..color = rig.art.tint.withValues(alpha: .19 * alpha));
}
