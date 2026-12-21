part of 'pixel.dart';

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
    final art = frame.art!;
    final (_, beat) = art.beats;
    final point = frame.style == FightingStyle.spear || art.thrust;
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
    if (frame != null) {
      final art = frame.art!;
      final (load, _) = art.beats;
      final style = frame.style;
      final heavy = style == FightingStyle.mace;
      final point = style == FightingStyle.spear || art.thrust;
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
        final t = _unit((frame.contact - delay) / (1 - delay));
        final (slope, duration) = switch (style) {
          FightingStyle.mace => (.94, .27),
          FightingStyle.dagger => (.73, .14),
          _ => (.86, .21),
        };
        final sweep = _smooth(t) - slope * t * t * (1 - t);
        final guard = reverse ? (stance.farHand ? .17 : -.13) : load.roll.clamp(-.36, .86);
        final u = _unit(recover / duration);
        final momentum =
            slope * duration * Dur.returnStep.inMicroseconds / ((1 - delay) * (Dur.out + Dur.hold).inMicroseconds);
        final follow = momentum * (u - .5 * u * u);
        final reset = _smooth((recover - duration) / (1 - duration));
        final arc = guard + (aim - guard) * (sweep + follow);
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
