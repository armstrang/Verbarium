part of 'pixel.dart';

/// Two hinged segments. The elbow (or knee) is the intersection of circles
/// around the two anchors. At full extension they meet without a flip.
Offset _hinge(Offset root, Offset end, double upper, double lower, {bool reverse = false}) {
  final axis = end - root;
  final length = max(.00001, axis.distance);
  final along = ((length * length + upper * upper - lower * lower) / (2 * length)).clamp(0.0, length);
  final bend = sqrt(max(0.0, upper * upper - along * along)) * (reverse ? -1 : 1);
  return root + (axis * along + Offset(-axis.dy, axis.dx) * bend) / length;
}

/// Foot targets are relative to the moving pelvis. The leading boot lifts
/// first. The trailing boot pushes off, follows, and returns first on retreat.
class _Steps {
  final Offset front, rear;
  const _Steps(this.front, this.rear);

  factory _Steps.at(BattleFrame? frame, CombatArt art, double taunt, double accent, double distance) {
    if (art.planted) return const _Steps(Offset.zero, Offset.zero);
    if (frame == null) {
      final stamp = art._opening == _Cue.stamp || art._reply == _Cue.stamp;
      final stampTime = art._opening == _Cue.stamp ? taunt / .16 : (taunt - art.pivot + .15) / .15;
      final lift = stamp ? .082 * sin(pi * _unit(stampTime)) : 0.0;
      final invite = art._reply == _Cue.feint || art._reply == _Cue.charge;
      return _Steps(Offset(invite ? .055 * accent : 0, -lift), Offset.zero);
    }
    if (frame.recoil > 0) return _Steps(Offset(.04, -.035) * frame.recoil, Offset.zero);
    if (frame.style.ranged) return const _Steps(Offset.zero, Offset.zero);
    final travel = frame.travel, back = frame.retreat;
    final stride = min(.245, distance);
    final push = stride * travel * (1 - back);
    final lead = _smooth(travel / .77) * (1 - _smooth((back - .25) / .75));
    final trail = _smooth((travel - .32) / .68) * (1 - _smooth(back / .72));
    const spread = .038, lift = .052;
    final lunge = frame.drive;
    return _Steps(
      Offset(stride * lead - push + spread * lunge, -lift * sin(pi * lead)),
      Offset(stride * trail - push - .58 * spread * lunge, -lift * .72 * sin(pi * trail)),
    );
  }
}

class _Skeleton {
  final _Stance stance;
  final double aspect;
  final Offset grip;
  late final Offset hand, elbowDelta, shoulder;
  late final Offset frontKnee, rearKnee;
  late final Offset wristDelta;
  _Skeleton(this.stance, this.aspect, this.grip) {
    final s = stance;
    final side = s.farHand ? -.065 : .067;
    final socket = Offset(side, .28);
    shoulder = socket + chest(socket);
    final wrist = Offset((grip.dx - .5) * aspect, grip.dy);
    wristDelta = chest(socket) + Offset(s.reach, s.wrist);
    hand = wrist + wristDelta;
    final restElbow = _hinge(socket, wrist, .145, .163);
    final elbow = _hinge(shoulder, hand, .145, .163);
    elbowDelta = elbow - restElbow;
    frontKnee = _knee(.055, .119, s.steps.front);
    rearKnee = _knee(-.046, -.125, s.steps.rear);
  }

  Offset _knee(double hip, double ankle, Offset foot) {
    final origin = Offset(hip, .53);
    final end = Offset(ankle, .938);
    final moved = origin + Offset(stance.hip, stance.rise * .72);
    return _hinge(moved, end + foot, .219, .218, reverse: true) - _hinge(origin, end, .219, .218, reverse: true);
  }

  Offset chest(Offset p) {
    final s = stance;
    return Offset(s.hip + s.lean * (.58 - p.dy), s.rise + s.lean * p.dx * .45);
  }

  /// Blend at the hip and knee, leaving the boot rigid below the ankle.
  Offset deform(_Pin p) {
    final s = stance;
    final x = (p.x - .5) * aspect;
    final head = p.head * s.nod;
    final body = chest(Offset(x, p.y)) + Offset(head * (.225 - p.y), head * x);
    var shift = body;
    if (p.leg > 0) {
      final foot = s.steps.rear + (s.steps.front - s.steps.rear) * p.front;
      final knee = rearKnee + (frontKnee - rearKnee) * p.front;
      final leg = knee + (foot - knee) * p.ankle;
      shift += (leg - shift) * p.leg;
    }
    final weight = s.farHand ? 0.0 : p.hand;
    if (weight > 0 && p.shaft == 0) {
      final arm = elbowDelta + (wristDelta - elbowDelta) * p.wrist;
      shift += (arm - shift) * weight * (.34 + .66 * p.wrist);
    }
    if (p.shaft > 0) {
      final held = wristDelta * ((1 - p.y) / (1 - grip.dy));
      shift += (held - shift) * p.shaft;
    }
    if (p.bowWeight > 0) {
      final lift = max(wristDelta.dy, -.042 - .36 * p.y);
      final distance = p.y - grip.dy;
      final flex = s.pull * distance * distance * .144;
      shift += (Offset(wristDelta.dx - flex, lift) - shift) * p.bowWeight;
    }
    return shift + Offset(s.flutter, -s.flutter * .42) * p.hem;
  }
}

/// Stage coordinates shared by the caster, enemy, sparks and dust.
/// A guard receives the charge. For a long arena both fighters close the gap.
class CombatSpacing {
  final double stride, approach;
  final Offset target;
  const CombatSpacing._(this.stride, this.approach, this.target);

  factory CombatSpacing({
    required CombatArt art,
    required FightingStyle style,
    required String sprite,
    required Offset origin,
    required double width,
    required Offset enemy,
    required double foeSize,
  }) {
    final h = width * 1.125;
    if (style.ranged) {
      return CombatSpacing._(0, 0, enemy - Offset(0, min(foeSize * .69, h * .58)));
    }
    final pole = _Haft.grips[sprite];
    final blade = _Blade.cuts[sprite];
    final (_, strike) = art.beats;
    final grip = Offset(pole?.x ?? blade?.x ?? .8, pole?.y ?? blade?.y ?? .38);
    final tip = Offset(pole?.tipX ?? blade?.tipX ?? .95, pole?.tipY ?? blade?.tip ?? 0);
    final far = pole?.farHand ?? false;
    final aspect = sprite.startsWith('f-') ? .50 : .61;
    final extension = Offset((tip.dx - grip.dx) * aspect, tip.dy - grip.dy).distance;
    final wrist = Offset(
      (grip.dx - .5) * aspect + .47 * strike.lean + .025 + strike.reach + (far ? .127 : 0),
      grip.dy - (far ? .095 : 0) + strike.sink * .78 + strike.lean * (far ? -.065 : .067) * .45 - strike.lift,
    );
    final contact = origin + Offset(width * .5, -h) + (wrist + Offset.fromDirection(art.pitch, extension)) * h;
    final gap = max(0.0, enemy.dx - contact.dx);
    final step = art.planted ? 0.0 : min(gap, h * .59);
    return CombatSpacing._(step, gap - step, contact + Offset(step, 0));
  }

  Offset foeOffset(BattleFrame frame) {
    final advance = _smooth(frame.travel / .9) * (1 - frame.retreat);
    return Offset(-approach * advance, -min(6.0, approach * .09) * sin(pi * advance));
  }
}

/// Draw a strip of the original sleeve between two animated joints. The
/// rounded ends overlap at the hinge, so a bent elbow cannot split open.
void _sleeve(
  Canvas canvas,
  ui.Image image,
  double h,
  Offset from,
  Offset to,
  Offset start,
  Offset end,
  double halfWidth,
) {
  Offset tex(Offset p) => Offset(p.dx * image.width, p.dy * image.height);
  final axis = tex(to) - tex(from);
  final target = end - start;
  if (target.distance < .001 || axis.distance < .001) return;
  canvas.save();
  canvas.translate(start.dx, start.dy);
  canvas.rotate(target.direction);
  final r = h * halfWidth;
  final rect = Rect.fromLTRB(-r * .65, -r, target.distance + r * .88, r);
  final shape = RRect.fromRectAndRadius(rect, Radius.circular(r * .77));
  canvas.drawRRect(shape, Paint()..color = const Color(0xff39251c));
  canvas.clipRRect(shape);
  canvas.scale(target.distance / axis.distance, h / image.height);
  canvas.rotate(-axis.direction);
  canvas.drawImage(image, -tex(from), Paint()..filterQuality = FilterQuality.medium);
  canvas.restore();
}

class _WeaponArm {
  static const sleeves = {
    'f-berserker': (Offset(.468, .245), Offset(.396, .37)),
    'f-assassin': (Offset(.399, .28), Offset(.365, .40)),
    'f-nightblade': (Offset(.529, .275), Offset(.45, .424)),
    'f-rogue': (Offset(.457, .251), Offset(.385, .385)),
    'f-trickster': (Offset(.448, .289), Offset(.373, .443)),
  };
  static void paint(Canvas canvas, _Rig rig, ui.Image image, _Skeleton bones, double h, Offset center) {
    final grip = bones.grip;
    final hand = center + bones.hand * h;
    final sleeve = sleeves[rig.sprite];
    final weight = _smooth(bones.stance.strike * 2);
    if (sleeve == null && weight > 0) {
      final shoulder = center + bones.shoulder * h;
      final elbow = _hinge(shoulder, hand, .147 * h, .164 * h);
      final fabric = Offset(grip.dx - .148, grip.dy - .018);
      _sleeve(canvas, image, h, fabric, grip, Offset.lerp(hand, elbow, weight)!, hand, .028 * weight);
    }
    if (sleeve != null) {
      final (socket, crook) = sleeve;
      Offset source(Offset uv) => Offset((uv.dx - .5) * bones.aspect, uv.dy);
      final shoulder = source(socket) + bones.chest(source(socket));
      final rest = source(crook) + bones.chest(source(crook));

      final elbow = Offset.lerp(rest, _hinge(shoulder, bones.hand, .17, .166), weight)!;
      if (weight > 0) {
        final vacated = center + (source(grip) + bones.chest(source(grip))) * h;
        final cape = Rect.fromLTWH(.21 * image.width, .49 * image.height, .15 * image.width, .18 * image.height);
        final patch = Rect.fromCenter(center: vacated - Offset(0, .052 * h), width: .095 * h, height: .186 * h);
        canvas.save();
        canvas.clipPath(Path()..addOval(patch));
        canvas.drawImageRect(image, cape, patch, Paint()..color = Colors.white.withValues(alpha: weight));
        canvas.restore();
      }
      _sleeve(canvas, image, h, socket, crook, center + shoulder * h, center + elbow * h, .043);
      _sleeve(canvas, image, h, crook, grip, center + elbow * h, hand, .033);
    }
    // The fist follows the shaft even when it swings across the silhouette.
    final r = h * .034;
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: hand, radius: r)));
    canvas.drawImageRect(
      image,
      Rect.fromCenter(
        center: Offset(grip.dx * image.width, grip.dy * image.height),
        width: image.height * .068,
        height: image.height * .068,
      ),
      Rect.fromCircle(center: hand, radius: r),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }
}
