part of 'pixel.dart';

/// The tip can only reach the annulus swept by the two bones. An unreachable
/// wrist target stops at full extension instead of pulling the elbow apart.
class JointChain {
  final Offset root, hinge, end;
  const JointChain._(this.root, this.hinge, this.end);

  factory JointChain(Offset root, Offset target, double upper, double lower, {bool reverse = false}) {
    assert(upper > 0 && lower > 0);
    final delta = target - root;
    final length = delta.distance;
    final axis = length > 1e-8 ? delta / length : const Offset(0, 1);
    final reach = length.clamp(max(1e-8, (upper - lower).abs()), upper + lower).toDouble();
    final along = (reach * reach + (upper - lower) * (upper + lower)) / (2 * reach);
    final height = sqrt(max(0.0, upper * upper - along * along));
    final normal = Offset(-axis.dy, axis.dx);
    return JointChain._(root, root + axis * along + normal * (reverse ? -height : height), root + axis * reach);
  }
}

/// Rigid transform in body heights. Only the joints blend between transforms.
class _Bone {
  final Offset pivot, origin;
  final double cosine, sine;
  _Bone(this.pivot, this.origin, double angle) : cosine = cos(angle), sine = sin(angle);
  Offset place(Offset p) {
    final x = p.dx - pivot.dx, y = p.dy - pivot.dy;
    return origin + Offset(cosine * x - sine * y, sine * x + cosine * y);
  }
}

class _Steps {
  final Offset front, rear;
  const _Steps(this.front, this.rear);
  static const planted = _Steps(Offset.zero, Offset.zero);
  factory _Steps.at(BattleFrame? frame, CombatArt art, double taunt, double accent, double distance) {
    if (art.planted) return planted;
    if (frame == null) {
      final stamp = art._opening == _Cue.stamp || art._reply == _Cue.stamp;
      final t = art._opening == _Cue.stamp ? taunt / .16 : (taunt - art.pivot + .15) / .15;
      final lift = stamp ? .046 * sin(pi * _unit(t)) : 0.0;
      final invite = art._reply == _Cue.feint || art._reply == _Cue.charge;
      return _Steps(Offset(invite ? .032 * accent : 0, -lift), Offset.zero);
    }
    if (frame.recoil > 0) return _Steps(const Offset(.035, -.022) * frame.recoil, Offset.zero);
    if (frame.style.ranged) return planted;
    // Anchor boots in stage space. The lead foot plants first, the trailing
    // foot pushes off last. Reverse the order on the way back.
    final outward = frame.travel, inward = frame.retreat;
    final center = distance * outward * (1 - inward);
    final lead = _smooth(outward / .82) * (1 - _smooth((inward - .22) / .78));
    final trail = _smooth((outward - .22) / .78) * (1 - _smooth(inward / .82));
    return _Steps(
      Offset((distance + .022) * lead - center, -.038 * sin(pi * lead)),
      Offset(max(0.0, distance - .022) * trail - center, -.027 * sin(pi * trail)),
    );
  }
}

class _Leg {
  final _Bone thigh, shin;
  final Offset boot;
  const _Leg._(this.thigh, this.shin, this.boot);

  factory _Leg(double hipX, double ankleX, Offset pelvis, Offset foot) {
    final hip = Offset(hipX, .528);
    final ankle = Offset(ankleX, .932);
    JointChain solve(Offset root, Offset end) => JointChain(root, end, .22, .215, reverse: true);
    final rest = solve(hip, ankle);
    final pose = solve(hip + pelvis, ankle + foot);
    // Project the bend into the three-quarter view of the illustrated boots.
    final top = ((pose.hinge - pose.root).direction - (rest.hinge - hip).direction).clamp(-.31, .31);
    final bottom = ((pose.end - pose.hinge).direction - (rest.end - rest.hinge).direction).clamp(-.30, .30);
    return _Leg._(_Bone(hip, pose.root, top), _Bone(ankle, ankle + foot, bottom), foot);
  }

  Offset place(_Pin p) {
    if (p.ankle == 1) return p.rest + boot;
    if (p.knee == 0) return thigh.place(p.rest);
    final lower = shin.place(p.rest);
    if (p.knee < 1) return Offset.lerp(thigh.place(p.rest), lower, p.knee)!;
    return Offset.lerp(lower, p.rest + boot, p.ankle)!;
  }
}

class _Skeleton {
  final _Stance stance;
  final double aspect;
  final Offset grip;
  late final _Bone body, head, weapon;
  late final _Leg front, rear;
  late final JointChain arm;
  late final Offset hand;
  late final double activity;
  static const hip = Offset(0, .528);
  static const neck = Offset(.025, .211);

  static Offset socket(bool near) => near ? const Offset(-.04, .26) : const Offset(.064, .275);

  static JointChain reach(Offset shoulder, Offset wanted) => JointChain(shoulder, wanted, .151, .169);

  _Skeleton(this.stance, this.aspect, this.grip, _Bow? bow, _Staff? staff) {
    final s = stance;
    final pelvis = Offset(s.hip, s.rise);
    body = _Bone(hip, hip + pelvis, s.lean);
    head = _Bone(neck, body.place(neck), s.lean * .68 + s.nod);
    front = _Leg(.053, .127, pelvis, s.steps.front);
    rear = _Leg(-.052, -.124, pelvis, s.steps.rear);
    final wrist = local(grip);
    final shoulder = body.place(socket(s.farHand));
    var wanted = body.place(wrist) + Offset(s.reach, s.wrist);
    if (bow != null) {
      final raised = shoulder + Offset(.317, -.024 + .017 * s.release);
      wanted = Offset.lerp(wanted, raised, _smooth(s.aim * 1.35))!;
    }
    arm = reach(shoulder, wanted);
    activity = _smooth((arm.end - body.place(wrist)).distance / .07);
    if (staff != null) {
      final foot = local(Offset(staff.foot, 1));
      final angle = (arm.end - foot).direction - (wrist - foot).direction;
      weapon = _Bone(foot, foot, angle);
      hand = weapon.place(wrist);
    } else {
      hand = arm.end;
      weapon = _Bone(wrist, hand, s.lean * .34 - s.aim * .055 + s.release * .055);
    }
  }

  Offset local(Offset uv) => Offset((uv.dx - .5) * aspect, uv.dy);

  Offset project(_Pin p) {
    final rest = p.rest;
    if (p.shaft == 1) return weapon.place(rest);
    if (p.head == 1 && p.shaft == 0) return head.place(rest);
    var result = body.place(rest);
    if (p.head > 0) result = Offset.lerp(result, head.place(rest), p.head)!;
    if (p.leg > 0) {
      final leg = p.front == 1
          ? front.place(p)
          : p.front == 0
          ? rear.place(p)
          : Offset.lerp(rear.place(p), front.place(p), p.front)!;
      result = Offset.lerp(result, leg, p.leg)!;
    }
    if (p.hem > 0) result += Offset(stance.flutter, -stance.flutter * .36) * p.hem;
    if (p.shaft > 0) result = Offset.lerp(result, weapon.place(rest), p.shaft)!;
    return result;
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
    final pelvis = Offset(.115 * strike.lean + .018, strike.sink * .43);
    final torso = _Bone(_Skeleton.hip, _Skeleton.hip + pelvis, strike.lean * .83);
    final wanted =
        torso.place(Offset((grip.dx - .5) * aspect, grip.dy)) +
        Offset(strike.reach + (far ? .127 : 0), -strike.lift - (far ? .095 : 0));
    final wrist = _Skeleton.reach(torso.place(_Skeleton.socket(far)), wanted).end;
    final contact = origin + Offset(width * .5, -h) + (wrist + Offset.fromDirection(art.pitch, extension)) * h;
    final gap = max(0.0, enemy.dx - contact.dx);
    final step = art.planted ? 0.0 : min(gap, h * .31);
    return CombatSpacing._(step, gap - step, contact + Offset(step, 0));
  }

  Offset foeOffset(BattleFrame frame) {
    final advance = _smooth(frame.travel / .9) * (1 - frame.retreat);
    return Offset(-approach * advance, -min(6.0, approach * .09) * sin(pi * advance));
  }
}

/// Sample the sleeve at the body's uniform scale, even at full extension.
/// The two cuffs overlap at the elbow instead of scaling the source strip.
void _sleeve(
  Canvas canvas,
  ui.Image image,
  double h,
  Offset from,
  Offset to,
  Offset start,
  Offset end,
  double halfWidth,
  double opacity,
) {
  final target = end - start;
  if (target.distance < .001 || opacity <= 0) return;
  Offset tex(Offset p) => Offset(p.dx * image.width, p.dy * image.height);
  final axis = tex(to) - tex(from);
  final length = target.distance, r = h * halfWidth;
  canvas.save();
  canvas.translate(start.dx, start.dy);
  canvas.rotate(target.direction);
  final outline = RRect.fromRectAndRadius(Rect.fromLTRB(-r * .72, -r, length + r * .74, r), Radius.circular(r * .87));
  canvas.drawRRect(outline, Paint()..color = const Color(0xff493023).withValues(alpha: opacity));
  canvas.clipRRect(outline);
  final scale = h / image.height;
  final visible = min(length, axis.distance * scale);
  if (length - visible > r * .6) {
    final band = Paint()
      ..color = const Color(0xffb18c59).withValues(alpha: opacity * .78)
      ..strokeWidth = r * .15;
    canvas.drawLine(Offset(r * .32, -r * .91), Offset(r * .32, r * .91), band);
    canvas.drawLine(Offset(length - visible, -r * .94), Offset(length - visible, r * .94), band);
  }
  canvas.translate(length - visible, 0);
  canvas.clipRect(Rect.fromLTRB(-r * .72, -r, visible + r * .74, r));
  canvas.scale(scale);
  canvas.rotate(-axis.direction);
  canvas.drawImage(
    image,
    -tex(from),
    Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Colors.white.withValues(alpha: opacity),
  );
  canvas.restore();
}

void _cloakFold(Canvas canvas, ui.Image image, Path fold, double h, double opacity) {
  if (opacity <= 0) return;
  final bounds = fold.getBounds();
  final sample = Rect.fromCenter(
    center: Offset(.255 * image.width, .564 * image.height),
    width: bounds.width * image.height / h,
    height: bounds.height * image.height / h,
  );
  canvas.save();
  canvas.clipPath(fold);
  canvas.drawImageRect(
    image,
    sample,
    bounds,
    Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Colors.white.withValues(alpha: opacity),
  );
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
    final sleeve = sleeves[rig.sprite];
    final arm = bones.arm;
    final hand = center + arm.end * h;
    final root = center + arm.root * h;
    final elbow = center + arm.hinge * h;
    final weight = bones.activity;
    if (sleeve != null) {
      final (socket, crook) = sleeve;
      final rest = center + bones.body.place(bones.local(crook)) * h;
      final joint = Offset.lerp(rest, elbow, _smooth(bones.stance.strike))!;
      final oldHand = center + bones.body.place(bones.local(grip)) * h;
      final fold = Path()
        ..moveTo(root.dx - .025 * h, root.dy)
        ..lineTo(rest.dx - .037 * h, rest.dy)
        ..lineTo(oldHand.dx - .039 * h, oldHand.dy + .031 * h)
        ..lineTo(oldHand.dx + .041 * h, oldHand.dy + .026 * h)
        ..lineTo(rest.dx + .037 * h, rest.dy)
        ..lineTo(root.dx + .017 * h, root.dy)
        ..close();
      _cloakFold(canvas, image, fold, h, weight);
      _sleeve(canvas, image, h, socket, crook, root, joint, .039, weight);
      _sleeve(canvas, image, h, crook, grip, joint, hand, .031, weight);
    } else if (_Bow.bows[rig.sprite] case final bow?) {
      // The arm behind the bow is foreshortened in the resting portrait.
      // Sample the matching, fully visible bracer on the string arm.
      final (shoulder, crook) = _Bow.arms[rig.sprite]!;
      _sleeve(canvas, image, h, shoulder, crook, root, elbow, .035, weight);
      _sleeve(canvas, image, h, crook, bow.hand, elbow, hand, .03, weight);
    } else {
      final forearm = Offset(grip.dx - .17, grip.dy + .017);
      final upper = Offset(grip.dx - .29, grip.dy - .086);
      _sleeve(canvas, image, h, upper, forearm, root, elbow, .035, weight);
      _sleeve(canvas, image, h, forearm, grip, elbow, hand, .032, weight);
    }
  }

  static void fist(Canvas canvas, ui.Image image, Offset grip, Offset hand, double h) {
    final r = h * .033;
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: hand, radius: r)));
    canvas.drawImageRect(
      image,
      Rect.fromCenter(
        center: Offset(grip.dx * image.width, grip.dy * image.height),
        width: image.height * .066,
        height: image.height * .066,
      ),
      Rect.fromCircle(center: hand, radius: r),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }
}
