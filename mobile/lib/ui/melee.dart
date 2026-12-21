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
  double get incline =>
      .072 * balance +
      (dagger
              ? .18
              : point
              ? .13
              : .106) *
          push +
      .025 * finish;
  double get sink => (dagger ? .033 : .024) * balance + (dagger ? .048 : .035) * push;
  double get sight => .088 * balance - .022 * push - .032 * finish + (low || point ? .075 * ready : 0);
  double get coil => -.044 * balance + .072 * (push - frame.drive);
  double get drag => -.026 * sin(pi * out) + .017 * sin(pi * back);
  Offset get shoulder {
    final roll = _smooth(out / .86) * (1 - _smooth((back - .15) / .64));
    return Offset((across ? .056 : .021) * roll - .014 * balance, -.014 * roll + .01 * finish);
  }

  /// Chamber, extend, follow through and fold. The return is lower than
  /// the attack on a high cut and higher on an underhand cut.
  Offset wrist(Offset socket, Offset relaxed) {
    final (_, hit) = art.beats;
    final height = art.pitch * .054 - .45 * hit.lift;
    final (guard, strike, bow, follow, fold) = switch ((point, dagger, low)) {
      (true, _, _) => (
        Offset(across ? .092 : .145, .148 + height),
        Offset(.34, .098 + height),
        const Offset(0, -.013),
        const Offset(-.012, .003),
        const Offset(.175, .126),
      ),
      (_, true, _) => (
        Offset(across ? .051 : .141, low ? .205 : .106),
        Offset(.30, (low ? .095 : .12) + height),
        Offset(.025, low ? .042 : -.052),
        Offset(-.024, low ? -.043 : .038),
        Offset(.15, low ? .113 : .162),
      ),
      (_, _, true) => (
        const Offset(.156, .068),
        Offset(.294, .052 + height),
        const Offset(.044, .038),
        const Offset(-.021, -.046),
        const Offset(.163, .102),
      ),
      _ => (
        const Offset(.136, .066),
        Offset(.302, .129 + height),
        const Offset(.05, -.061),
        const Offset(-.016, .058),
        const Offset(.188, .18),
      ),
    };
    final start = art.delay * .26;
    final t = _smooth((out - start) / (1 - start));
    final arc = Offset.lerp(guard, strike, t)! + bow * (4 * t * (1 - t));
    final catchTime = point
        ? .1
        : dagger
        ? .15
        : .21;
    final catchWeight = _smooth(back / catchTime);
    final withdraw = _smooth((back - catchTime) / (dagger ? .47 : .59));
    final held = Offset.lerp(arc + follow * catchWeight, fold, withdraw)!;
    // Lift a hanging sword out of its vertical rest before the hips sink.
    // Lower it back to the floor only after the body is upright again.
    final lift = low && !dagger ? .036 * sin(pi * ready) : 0.0;
    return Offset.lerp(relaxed, socket + held, ready)! - Offset(0, lift);
  }

  double rotation(Offset shaft, double idle) {
    final aim = art.pitch - shaft.direction;
    if (point) {
      // Lower the point before extending, keeping it on the attack line
      // as the elbow withdraws. Only then bring the shaft upright.
      final alignment = _smooth(out / .47);
      final chamber = aim + (low ? .18 : -.14);
      final angle = chamber + (aim - chamber) * alignment;
      final hold = back > 0 ? 1 - _smooth((back - .42) / .58) : ready;
      return idle * (1 - hold) + angle * hold;
    }
    // Unwind the forearm after the hand starts moving. Keep angular
    // velocity continuous at impact, then brake without a second swing.
    // Present the low blade away from the boot before the knees bend.
    final guard = low
        ? (dagger ? -.35 : -.62)
        : dagger
        ? -.24
        : -.38;
    final start = (dagger ? .09 : .16) + art.delay * .24;
    final duration = dagger ? .14 : .205;
    final sweep = _sweep(frame, start, dagger ? 1.18 : 1.1, duration);
    final hold = back > 0 ? 1 - _smooth((back - duration) / (1 - duration)) : ready;
    return idle * (1 - hold) + (guard + (aim - guard) * sweep) * hold;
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
