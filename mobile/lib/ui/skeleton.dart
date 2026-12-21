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

/// Ankle displacements relative to the moving pelvis frame, in body heights.
/// The front boot lands before the back foot leaves its toe. Sampling the same
/// path backwards makes the back foot lead the recovery.
class Footwork {
  final Offset front, rear;
  final double frontRoll, rearRoll;
  const Footwork._(this.front, this.rear, [this.frontRoll = 0, this.rearRoll = 0]);
  static const planted = Footwork._(Offset.zero, Offset.zero);

  static Footwork _gesture(CombatArt art, double taunt, double accent) {
    if (art.planted) return planted;
    final stamp = art._opening == _Cue.stamp || art._reply == _Cue.stamp;
    final t = art._opening == _Cue.stamp ? taunt / .16 : (taunt - art.pivot + .15) / .15;
    final lift = stamp ? .046 * sin(pi * _unit(t)) : 0.0;
    final invite = art._reply == _Cue.feint || art._reply == _Cue.charge;
    return Footwork._(Offset(invite ? .032 * accent : 0, -lift), Offset.zero);
  }

  // Pivot the boot around the toe on push-off or the heel on landing.
  static Offset _roll(double angle) {
    final pivot = Offset(angle > 0 ? .065 : -.035, .068);
    return _Bone(pivot, pivot, angle).place(Offset.zero);
  }

  factory Footwork.step(BattleFrame frame, double distance, {required double height}) {
    if (frame.recoil > 0 && height > 0) {
      // The stage recoils in pixels. Undo it at the planted soles so the
      // knees take the hit while the chest is thrown back.
      final brace = -frame.offset(0, height / 1.125) / height;
      return Footwork._(brace, brace);
    }
    if (frame.art?.planted == true || frame.style.ranged || distance <= 0) return planted;
    final progress = frame.travel * (1 - frame.retreat);
    if (progress == 0) return planted;
    final center = distance * progress;
    final scale = _unit(distance / .16);
    if (frame.style.lunges) {
      // Only one foot travels. Pivot on the rear toe until the lead foot
      // has come home. The weight starts to shift back before the foot lifts.
      final retreat = frame.recovery > 0;
      final stride = _smooth(progress / (retreat ? .83 : .74));
      final lift = 4 * stride * (1 - stride);
      final roll = -.12 * lift * scale;
      final toe = .32 * scale * _smooth(progress);
      return Footwork._(
        Offset((distance + .028 * scale) * stride - center, -(retreat ? .024 : .039) * lift * scale) + _roll(roll),
        Offset(-center, 0) + _roll(toe),
        roll,
        toe,
      );
    }
    final landing = frame.airborne && frame.recovery == 0 ? .78 : .50;
    final lead = _smooth(progress / landing);
    final trail = _smooth((progress - 1 + landing) / landing);
    final frontLift = 4 * lead * (1 - lead);
    final rearLift = 4 * trail * (1 - trail);
    // A forward stride presents the heel. On withdrawal lead with the
    // ball of the rear foot and clear the front toe more gently.
    final returning = frame.recovery > 0;
    final heel = (returning ? -.08 : -.17) * frontLift * scale;
    final toe = (returning ? .18 : .27) * _smooth(progress / .47) * (1 - trail) * scale;
    return Footwork._(
      Offset((distance + .028 * scale) * lead - center, -(returning ? .027 : .042) * frontLift * scale) + _roll(heel),
      Offset((distance - .055 * scale) * trail - center, -(returning ? .046 : .032) * rearLift * scale) + _roll(toe),
      heel,
      toe,
    );
  }

  // Allow the pelvis to sink when a wide stance would otherwise stretch a
  // knee straight. Keep a little flexion to avoid a pop at full extension.
  Offset support(Offset pelvis) {
    double limit(Offset ankle, double separation) {
      final dx = separation + ankle.dx - pelvis.dx;
      const length = _Leg.upper + _Leg.lower - .003;
      return .404 + ankle.dy - sqrt(max(0, length * length - dx * dx));
    }

    return Offset(pelvis.dx, max(pelvis.dy, max(limit(front, .074), limit(rear, -.072))));
  }
}

class _Leg {
  static const upper = .22, lower = .215;
  final _Bone thigh, shin, boot;
  const _Leg._(this.thigh, this.shin, this.boot);

  factory _Leg(double hipX, double ankleX, Offset pelvis, Offset foot, double roll) {
    final hip = Offset(hipX, .528);
    final ankle = Offset(ankleX, .932);
    JointChain solve(Offset root, Offset end) => JointChain(root, end, upper, lower, reverse: true);
    final rest = solve(hip, ankle);
    final pose = solve(hip + pelvis, ankle + foot);
    final top = (pose.hinge - pose.root).direction - (rest.hinge - hip).direction;
    final bottom = (pose.end - pose.hinge).direction - (rest.end - rest.hinge).direction;
    return _Leg._(_Bone(hip, pose.root, top), _Bone(ankle, pose.end, bottom), _Bone(ankle, pose.end, roll));
  }

  Offset place(_Pin p) {
    if (p.ankle == 1) return boot.place(p.rest);
    if (p.knee == 0) return thigh.place(p.rest);
    final lower = shin.place(p.rest);
    if (p.knee < 1) return Offset.lerp(thigh.place(p.rest), lower, p.knee)!;
    return Offset.lerp(lower, boot.place(p.rest), p.ankle)!;
  }
}

class _Skeleton {
  final _Stance stance;
  final double aspect;
  final Offset grip;
  late final _Bone lumbar, body, head, weapon;
  late final _Leg front, rear;
  late final JointChain arm;
  late final Offset hand;
  late final Offset elbowShift;
  late final double activity;
  static const hip = Offset(0, .528);
  static const waist = Offset(0, .394);
  static const neck = Offset(.025, .211);

  static Offset socket(bool near) => near ? const Offset(-.04, .26) : const Offset(.064, .275);

  static _Bone lowerBack(Offset pelvis, double lean, double twist) => _Bone(hip, hip + pelvis, lean * .61 + twist);
  static _Bone chest(_Bone lumbar, double lean) => _Bone(waist, lumbar.place(waist), 1.23 * lean);

  // The shoulder blade slides forward as the arm extends. Ease into extension
  // so a straight arm never snaps from a folded elbow to a locked joint.
  static JointChain reach(Offset shoulder, Offset wanted) {
    final delta = wanted - shoulder;
    final length = delta.distance;
    if (length <= .25) return JointChain(shoulder, wanted, .151, .169);
    final axis = delta / length;
    final root = shoulder + axis * (.032 * _smooth((length - .25) / .105));
    final reach = (wanted - root).distance;
    const soft = .289;
    final radius = reach <= soft ? reach : soft + .031 * (1 - exp(-(reach - soft) / .031));
    return JointChain(root, root + axis * radius, .151, .169);
  }

  _Skeleton(this.stance, this.aspect, this.grip, _Bow? bow, _Focus? staff) {
    final s = stance;
    final pelvis = s.pelvis;
    lumbar = lowerBack(pelvis, s.lean, s.twist);
    body = chest(lumbar, s.lean);
    head = _Bone(neck, body.place(neck), s.lean * .48 + s.nod);
    front = _Leg(.053, .127, pelvis, s.steps.front, s.steps.frontRoll);
    rear = _Leg(-.052, -.124, pelvis, s.steps.rear, s.steps.rearRoll);
    final wrist = local(grip);
    final shoulder = body.place(socket(s.farHand)) + (s.lunge?.shoulder ?? Offset.zero);
    var wanted = body.place(wrist) + Offset(s.reach, s.wrist);
    if (bow != null) {
      final raised = shoulder + Offset(.352 - .008 * s.release, -.052 + .012 * s.release);
      wanted = Offset.lerp(wanted, raised, _smooth(s.aim * 1.35))!;
    }
    final reaching = reach(shoulder, MeleePose._guide(shoulder, wanted, s));
    activity = _smooth((reaching.end - body.place(wrist)).distance / .07);
    if (staff != null && staff.planted) {
      final foot = local(Offset(staff.endX!, staff.endY!));
      final angle = (reaching.end - foot).direction - (wrist - foot).direction;
      weapon = _Bone(foot, foot, angle);
    } else if (staff != null) {
      weapon = body;
    } else {
      weapon = _Bone(wrist, reaching.end, s.lean * .34 - s.aim * .055 + s.release * .055);
    }
    hand = staff == null ? reaching.end : _prop(wrist);
    if (s.cast case final cast?) {
      // Solve the sleeve from the actual grip, including a grounded staff's
      // circular path. Only the elbow delta is projected onto the fabric.
      final rest = reach(shoulder, body.place(wrist));
      arm = reach(shoulder, hand);
      elbowShift = (arm.hinge - rest.hinge) * (.52 * cast.strength);
    } else {
      arm = reaching;
      elbowShift = Offset.zero;
    }
  }

  Offset local(Offset uv) => Offset((uv.dx - .5) * aspect, uv.dy);

  Offset _prop(Offset rest) {
    final cast = stance.cast;
    if (cast == null) return weapon.place(rest);
    if (cast.strength == 1) return cast._prop.place(rest);
    return Offset.lerp(weapon.place(rest), cast._prop.place(rest), cast.strength)!;
  }

  Offset project(_Pin p) {
    final rest = p.rest;
    if (p.shaft == 1) return _prop(rest);
    if (p.head == 1 && p.shaft == 0) return head.place(rest);
    var result = body.place(rest);
    if (p.lumbar > 0 && p.leg < 1) result = Offset.lerp(result, lumbar.place(rest), p.lumbar)!;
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
    if (p.sleeve > 0) result += elbowShift * p.sleeve;
    if (p.shaft > 0) result = Offset.lerp(result, _prop(rest), p.shaft)!;
    return result;
  }
}

/// Stage coordinates shared by the caster, enemy, sparks and dust.
/// A guard receives the charge. For a long arena both fighters close the gap.
class CombatSpacing {
  final double width, stride, approach;
  final Offset target;
  const CombatSpacing._(this.width, this.stride, this.approach, this.target);

  factory CombatSpacing({
    required CombatArt art,
    required FightingStyle style,
    required String sprite,
    required Offset origin,
    required double width,
    required Offset enemy,
    required double foeSize,
  }) {
    if (style.ranged) {
      return CombatSpacing._(width, 0, 0, enemy - Offset(0, min(foeSize * .69, width * 1.125 * .58)));
    }
    final strideLimit = switch (style) {
      FightingStyle.spear => .138,
      FightingStyle.sword => .132,
      FightingStyle.dagger => .15,
      _ =>
        art == CombatArt.berserker
            ? .16
            : art.leaps
            ? .31
            : .23,
    };
    final hit = MeleePose.sample(
      art: art,
      style: style,
      sprite: sprite,
      time: (Dur.windup + Dur.out + Dur.hold).inMicroseconds / Dur.swing.inMicroseconds,
      stride: art.planted ? 0 : strideLimit,
    );
    // On a narrow stage the weapon may already reach past the foe at zero stride.
    // Fit the whole figure, leaving room for a short step, so the tip and impact agree.
    final reach = .5 + 1.125 * (hit.tip.dx + (art.planted ? 0 : .03));
    final fitted = min(width, max(0.0, enemy.dx - origin.dx) / reach);
    final h = fitted * 1.125;
    final contact = origin + Offset(fitted * .5, -h) + hit.tip * h;
    final gap = max(0.0, enemy.dx - contact.dx);
    final step = art.planted ? 0.0 : min(gap, h * strideLimit);
    return CombatSpacing._(fitted, step, gap - step, contact + Offset(step, 0));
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
  // Shade around the cylinder even on foreshortened sleeves whose rear
  // seam is hidden by the original shoulder plate.
  final lining = Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        for (final tone in const [0xff3e302b, 0xff957555, 0xff664c39, 0xff291d1f])
          Color(tone).withValues(alpha: opacity),
      ],
      stops: const [0, .22, .51, 1],
    ).createShader(outline.outerRect);
  canvas.drawRRect(outline, lining);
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

void _cloakFold(Canvas canvas, ui.Image image, Path fold, double h, double opacity, {Rect? cloth}) {
  if (opacity <= 0) return;
  final bounds = fold.getBounds();
  final sample =
      cloth ??
      Rect.fromCenter(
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
  // Exposed sword and dagger arms have empty space behind the forearm. Trim the
  // painted cuff at the torso as its articulated replacement takes over.
  // Each pair is the side of the tunic and the lower edge of the sleeve.
  static const cuffs = {
    'f-blade': (.773, .458),
    'f-duelist': (.778, .46),
    'f-spellblade': (.763, .45),
    'rogue': (.786, .418),
    'nightblade': (.774, .456),
    'assassin': (.738, .494),
    'phantom': (.796, .424),
    'trickster': (.749, .452),
    'f-scout': (.772, .532),
  };

  static void trimCuff(Canvas canvas, _Skeleton bones, Offset center, double h, (double, double) cuff) {
    final (seam, bottom) = cuff;
    final x = 1 - (1 - seam) * bones.activity;
    Offset at(double x, double y) => center + bones.body.place(bones.local(Offset(x, y))) * h;
    final top = bones.grip.dy - .103;
    final edge = Path()..addPolygon([at(x, top), at(1.2, top), at(1.2, bottom), at(x, bottom)], true);
    edge.fillType = PathFillType.evenOdd;
    canvas.clipPath(edge..addRect(Rect.fromCircle(center: center, radius: h * 2)));
  }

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
      final joint = Offset.lerp(rest, elbow, weight)!;
      final oldHand = center + bones.body.place(bones.local(grip)) * h;
      final fold = Path()
        ..moveTo(root.dx - .025 * h, root.dy)
        ..lineTo(rest.dx - .037 * h, rest.dy)
        ..lineTo(oldHand.dx - .039 * h, oldHand.dy + .031 * h)
        ..lineTo(oldHand.dx + .041 * h, oldHand.dy + .026 * h)
        ..lineTo(rest.dx + .037 * h, rest.dy)
        ..lineTo(root.dx + .017 * h, root.dy)
        ..close();
      // Her hand borders the fur. A full-width sample would copy the old
      // glove onto the cloak again when the new arm swings forward.
      final cloth = rig.sprite == 'f-berserker'
          ? Rect.fromLTRB(image.width * .17, image.height * .27, image.width * .287, image.height * .55)
          : Rect.fromLTRB(image.width * .126, image.height * .48, image.width * .229, image.height * .61);
      _cloakFold(canvas, image, fold, h, weight, cloth: cloth);
      _sleeve(canvas, image, h, socket, crook, root, joint, .039, weight);
      _sleeve(canvas, image, h, crook, grip, joint, hand, .031, weight);
    } else if (_Bow.bows[rig.sprite] case final bow?) {
      // The arm behind the bow is foreshortened in the resting portrait.
      // Sample the matching, fully visible bracer on the string arm.
      final (shoulder, crook) = _Bow.arms[rig.sprite]!;
      _sleeve(canvas, image, h, shoulder, crook, root, elbow, .035, weight);
      _sleeve(canvas, image, h, crook, bow.hand, elbow, hand, .03, weight);
    } else {
      // Use the visible bracer as a material sample when the weapon
      // hand rests against the torso or is hidden behind the guard.
      final (upper, forearm, glove) = switch (rig.sprite) {
        'champion' ||
        'blademaster' ||
        'crusader' ||
        'duelist' => (const Offset(.52, .268), const Offset(.45, .402), const Offset(.73, .425)),
        'f-champion' ||
        'f-crusader' ||
        'f-fogbreaker' ||
        'f-justicar' => (const Offset(.54, .259), const Offset(.54, .366), Offset(.81, grip.dy)),
        'f-sovereign' => (const Offset(.534, .29), const Offset(.446, .396), grip),
        'f-ironclad' ||
        'f-templar' ||
        'f-inquisitor' ||
        'f-paragon' => (const Offset(.44, .272), const Offset(.36, .385), const Offset(.45, .531)),
        'f-blade' ||
        'f-duelist' ||
        'f-spellblade' ||
        'f-scout' ||
        'f-phantom' => (const Offset(.46, .245), const Offset(.38, .386), const Offset(.36, .516)),
        _ => (Offset(grip.dx - .31, grip.dy - .11), Offset(grip.dx - .225, grip.dy + .036), grip),
      };
      _sleeve(canvas, image, h, upper, forearm, root, elbow, .038, weight);
      _sleeve(canvas, image, h, forearm, glove, elbow, hand, .029, weight);
    }
  }

  static void fist(Canvas canvas, ui.Image image, Offset grip, Offset hand, double h, double turn) {
    final r = h * .033;
    canvas.save();
    canvas.translate(hand.dx, hand.dy);
    canvas.rotate(turn);
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)));
    canvas.drawImageRect(
      image,
      Rect.fromCenter(
        center: Offset(grip.dx * image.width, grip.dy * image.height),
        width: image.height * .066,
        height: image.height * .066,
      ),
      Rect.fromCircle(center: Offset.zero, radius: r),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }
}
