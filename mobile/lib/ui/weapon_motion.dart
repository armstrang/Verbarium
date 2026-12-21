part of 'pixel.dart';

/// Coordinates in the cropped texture, before it is scaled for the stage.
/// The head and butt share a rigid transform, even where the shaft crosses a boot.
class _Haft {
  final double x, y, tipX, tipY, width, butt, aspect;
  final bool banner, shield;
  final double? foot;
  const _Haft(
    this.x,
    this.y,
    this.tipX,
    this.tipY,
    this.width,
    this.aspect, {
    this.butt = 0,
    this.banner = false,
    this.shield = false,
    this.foot,
  });

  bool get reverse => tipY > y;
  bool get farHand => x < .50;
  double get top => reverse ? y - butt : tipY;
  double get bottom => reverse ? tipY : max(y, butt);

  (double, double) edges(double row) {
    final t = (row - y) / (tipY - y);
    final axis = t < 0 && foot != null ? x + (foot! - x) * (row - y) / (butt - y) : x + (tipX - x) * t;
    // The duelist's shield starts just to the right of the guard.
    if (shield) {
      final guard = 1 - _smooth((row - .33).abs() / .061);
      final half = .055 + .022 * guard;
      return (
        _unit(axis - half),
        row < .235 ? 1 : min(_unit(axis + half), .765 + .03 * guard + .235 * _smooth((.32 - row) / .073)),
      );
    }
    // A hanging dagger sits over the cloak. The wide crossguard and
    // tapered point need separate contours so no second edge stays behind.
    if (farHand && width < .10) {
      final guard = 1 - _smooth((t - .21).abs() / .14);
      final half = width * (1 - .8 * _smooth((t - .45) / .55)) + .042 * guard;
      return (_unit(axis - half), _unit(axis + half));
    }
    final flare = _smooth((t - .28) / .36);
    final shaft = min(width, .047);
    final half = shaft + (width - shaft) * flare;
    if (reverse && !farHand && tipY > .9 && x > .8) {
      final guard = 1 - _smooth((t - .215).abs() / .12);
      final left = axis - half - .085 * guard - .026 * (1 - _smooth(t / .14));
      return (_unit(left), t < .35 ? 1.0 : _unit(axis + half));
    }
    final flag = !reverse && x > .66 && t > .18 && width > .05;
    if (farHand && width > .1) {
      // The hanging mace passes in front of the fur cuff on the rear boot.
      final head = _smooth((row - .695) / .055);
      return (
        _unit(axis - .04) * (1 - head),
        min(.315 + .13 * (1 - _smooth((row - .51) / .18)), axis + .04 + head * width),
      );
    }
    final streamer = banner && row < y + .22;
    final outerStaff = foot != null && foot! > .90;
    final left = axis - half - (outerStaff && row >= y ? .015 : 0);
    return (_unit(left), flag || streamer || outerStaff ? 1.0 : _unit(axis + half));
  }

  static const grips = {
    'duelist': _Haft(.715, .411, .989, 0, .054, 432 / 616, butt: .482, shield: true),
    'guardian': _Haft(.811, .41, .973, 0, .105, 306 / 488, butt: .99, foot: .614, banner: true),
    'f-guardian': _Haft(.825, .341, .821, 0, .08, 295 / 501, butt: .96, banner: true),
    'sentinel': _Haft(.91, .343, .905, 0, .081, 242 / 495, butt: .973),
    'f-sentinel': _Haft(.821, .33, .82, 0, .077, 255 / 514, butt: .97, banner: true),
    'warden': _Haft(.841, .38, .957, 0, .094, 317 / 493, butt: .94, foot: .734),
    'f-warden': _Haft(.852, .33, .875, 0, .093, 279 / 506, butt: .95, banner: true),
    'bulwark': _Haft(.843, .439, .93, 0, .11, 303 / 503, butt: .881, foot: .766),
    'f-bulwark': _Haft(.84, .35, .84, 0, .161, 280 / 499, butt: .916, banner: true),
    'conqueror': _Haft(.818, .4, .927, 0, .125, 322 / 530, butt: .94, banner: true, foot: .722),
    'f-conqueror': _Haft(.846, .346, .893, 0, .084, 282 / 530, butt: .926, banner: true),
    'nightwatch': _Haft(.837, .404, .938, 0, .097, 306 / 493, butt: 1, banner: true, foot: .74),
    'f-nightwatch': _Haft(.90, .301, .948, .006, .09, 263 / 489, butt: .965, foot: .81),
    'peasant': _Haft(.855, .32, .818, .116, .098, 212 / 474, butt: 1, foot: .959),
    'f-peasant': _Haft(.895, .27, .889, .115, .084, 210 / 478, butt: .984, foot: .96),
    'monk': _Haft(.855, .349, .961, 0, .056, 274 / 467, butt: .992, foot: .688),
    'f-monk': _Haft(.898, .29, .947, .052, .048, 239 / 507, butt: .96),

    'cleric': _Haft(.789, .345, .892, 0, .132, 306 / 464, butt: .47),
    'f-cleric': _Haft(.82, .26, .82, .033, .163, 242 / 498, butt: .972),
    'paladin': _Haft(.784, .343, .898, 0, .14, 335 / 473, butt: .474),
    'f-paladin': _Haft(.864, .295, .878, .033, .143, 290 / 514, butt: .46),
    'warlord': _Haft(.811, .36, .885, .014, .156, 352 / 501, butt: .49),
    'f-warlord': _Haft(.839, .36, .878, .125, .137, 294 / 516, butt: .87),
    'templar': _Haft(.793, .35, .857, 0, .143, 322 / 473, butt: .52),
    'f-templar': _Haft(.828, .31, .84, 0, .139, 278 / 498, butt: .945),
    'inquisitor': _Haft(.81, .38, .89, .028, .143, 322 / 503, butt: .54),
    'f-inquisitor': _Haft(.863, .26, .897, .023, .109, 271 / 530, butt: .934),
    'ironclad': _Haft(.801, .34, .858, 0, .153, 322 / 467, butt: .48),
    'f-ironclad': _Haft(.876, .45, .851, .91, .121, 279 / 496),
    'paragon': _Haft(.773, .373, .895, 0, .169, 352 / 480, butt: .55),
    'f-paragon': _Haft(.817, .51, .883, .316, .154, 294 / 530, butt: .942),
    'berserker': _Haft(.745, .36, .832, 0, .163, 319 / 470, butt: .493),
    'f-berserker': _Haft(.398, .512, .151, .886, .152, 234 / 490),

    'scout': _Haft(.752, .39, .94, .257, .066, 267 / 474),
    'f-scout': _Haft(.91, .465, .793, .675, .05, 217 / 469),
    'rogue': _Haft(.91, .33, .958, .121, .071, 282 / 491, butt: .397),
    'f-rogue': _Haft(.365, .501, .247, .679, .044, 241 / 513),
    'nightblade': _Haft(.908, .363, .929, .065, .073, 297 / 466, butt: .451),
    'f-nightblade': _Haft(.433, .545, .586, .755, .048, 259 / 512),
    'assassin': _Haft(.892, .391, .932, .113, .076, 286 / 452, butt: .481),
    'f-assassin': _Haft(.36, .519, .221, .704, .047, 248 / 483),
    'trickster': _Haft(.884, .352, .982, .145, .057, 291 / 476, butt: .41),
    'f-trickster': _Haft(.35, .563, .442, .744, .046, 254 / 507),
    'phantom': _Haft(.902, .309, .988, .073, .056, 294 / 455, butt: .378),
    'f-phantom': _Haft(.871, .441, .791, .63, .036, 242 / 489),

    'f-crusader': _Haft(.866, .386, .86, .973, .05, 248 / 518, butt: .093),
    'f-blademaster': _Haft(.882, .393, .618, .973, .041, 264 / 506, butt: .094),
    'f-justicar': _Haft(.854, .452, .887, .985, .052, 275 / 516, butt: .035),
    'f-champion': _Haft(.842, .384, .835, .963, .049, 276 / 530, butt: .075),
    'f-spellblade': _Haft(.898, .396, .80, .986, .048, 274 / 512, butt: .048),
    'f-sovereign': _Haft(.609, .454, .606, .979, .038, 351 / 497, butt: .018),
    'f-fogbreaker': _Haft(.881, .393, .74, .942, .045, 259 / 528),
  };
}

/// Limbs and arrow shelf measured on each bow. The moving mesh and the
/// string sample exactly the same points, including on the return stroke.
class _Bow {
  final Offset upper, shelf, lower, hand;
  const _Bow(this.upper, this.shelf, this.lower, this.hand);
  static const bows = {
    'ranger': _Bow(Offset(0.847, 0.014), Offset(0.936, 0.35), Offset(0.878, 0.747), Offset(0.4, 0.52)),
    'f-ranger': _Bow(Offset(0.98, 0.087), Offset(0.9, 0.443), Offset(0.842, 0.692), Offset(0.395, 0.5)),
    'marksman': _Bow(Offset(0.868, 0.017), Offset(0.861, 0.389), Offset(0.801, 0.846), Offset(0.362, 0.555)),
    'f-marksman': _Bow(Offset(0.921, 0.074), Offset(0.91, 0.447), Offset(0.753, 0.931), Offset(0.59, 0.434)),
    'pathfinder': _Bow(Offset(0.852, 0.017), Offset(0.86, 0.4), Offset(0.79, 0.795), Offset(0.346, 0.542)),
    'f-pathfinder': _Bow(Offset(0.891, 0.09), Offset(0.94, 0.421), Offset(0.891, 0.761), Offset(0.422, 0.527)),
    'windrunner': _Bow(Offset(0.753, 0.015), Offset(0.856, 0.399), Offset(0.791, 0.857), Offset(0.428, 0.561)),
    'f-windrunner': _Bow(Offset(0.978, 0.062), Offset(0.89, 0.39), Offset(0.833, 0.715), Offset(0.502, 0.53)),
    'truthsayer': _Bow(Offset(0.831, 0.013), Offset(0.853, 0.397), Offset(0.81, 0.893), Offset(0.459, 0.563)),
    'f-truthsayer': _Bow(Offset(0.878, 0.141), Offset(0.919, 0.442), Offset(0.811, 0.91), Offset(0.542, 0.501)),
  };
  // Shoulder, crook and glove in the original texture. The loose sleeve is
  // redrawn as two links over the cloak when the string hand leaves the hip.
  static const arms = {
    'ranger': (Offset(.371, .265), Offset(.335, .389)),
    'f-ranger': (Offset(.445, .267), Offset(.402, .374)),
    'marksman': (Offset(.342, .30), Offset(.314, .407)),
    'f-marksman': (Offset(.46, .276), Offset(.38, .374)),
    'pathfinder': (Offset(.392, .305), Offset(.323, .423)),
    'f-pathfinder': (Offset(.48, .258), Offset(.414, .397)),
    'windrunner': (Offset(.435, .327), Offset(.348, .46)),
    'f-windrunner': (Offset(.51, .253), Offset(.483, .405)),
    'truthsayer': (Offset(.41, .34), Offset(.39, .453)),
    'f-truthsayer': (Offset(.425, .285), Offset(.49, .407)),
  };

  // Inner silhouette at tenths of texture height. Cut the bow away from
  // the jacket, quiver and front boot before posing the grip.
  static const contours = {
    'ranger': [.77, .81, .85, .85, .847, .85, .841, .818, .83, .83, .83],
    'f-ranger': [.96, .91, .849, .862, .821, .84, .804, .776, .80, .80, .80],
    'marksman': [.816, .835, .862, .823, .808, .807, .815, .815, .776, .76, .76],
    'f-marksman': [.873, .826, .844, .886, .857, .863, .88, .844, .79, .743, .72],
    'pathfinder': [.798, .806, .849, .83, .81, .80, .812, .747, .74, .74, .74],
    'f-pathfinder': [.814, .819, .861, .875, .868, .870, .834, .817, .811, .80, .80],
    'windrunner': [.691, .694, .786, .806, .789, .79, .804, .759, .75, .735, .73],
    'f-windrunner': [.95, .903, .863, .852, .831, .842, .817, .81, .797, .79, .79],
    'truthsayer': [.773, .798, .868, .847, .802, .811, .808, .806, .768, .768, .761],
    'f-truthsayer': [1.0, 1.0, .835, .904, .875, .887, .861, .845, .816, .771, .768],
  };

  (double, double) edges(String sprite, double row) {
    // The feathered hat extends past the upper limb, with a gap above it.
    if (sprite == 'f-truthsayer' && row < .2) {
      return (1 - .165 * _smooth((row - .1) / .035), 1);
    }
    final contour = contours[sprite]!;
    final step = min(9, (row * 10).floor());
    return (contour[step] + (contour[step + 1] - contour[step]) * (row * 10 - step), 1);
  }

  void trimSleeve(Canvas canvas, _Skeleton bones, String sprite, Offset center, double h, Size size) {
    final seam = switch (sprite) {
      'f-marksman' || 'f-pathfinder' => .79,
      'f-ranger' || 'f-truthsayer' => .767,
      'ranger' || 'truthsayer' => .72,
      _ => .70,
    };
    final x = seam + (1 - bones.activity) * (1 - seam);
    // Clear the old string between the hat and bow when the grip lifts.
    final brim = switch (sprite) {
      'f-pathfinder' => .91,
      'truthsayer' => .795,
      'f-ranger' || 'f-truthsayer' || 'f-marksman' => .815,
      'windrunner' => .727,
      _ => .765,
    };
    final hat = brim + (1 - bones.activity) * (1 - brim);
    final edge = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(h));
    for (final (i, uv) in [
      if (sprite == 'f-truthsayer') ...[
        const Offset(1.0, -.04),
        const Offset(1.0, .115),
        Offset(hat, .135),
      ] else
        Offset(hat, -.04),
      Offset(hat, .20),
      Offset(x, shelf.dy - .108),
      Offset(x, shelf.dy - .048),
      Offset(x, shelf.dy + .049),
      Offset(x + .11, shelf.dy + .105),
      Offset(1.4, shelf.dy + .105),
      const Offset(1.4, -.04),
    ].indexed) {
      final p = center + bones.body.place(bones.local(uv)) * h;
      if (i == 0) {
        edge.moveTo(p.dx, p.dy);
      } else {
        edge.lineTo(p.dx, p.dy);
      }
    }
    canvas.clipPath(edge..close());
  }

  void _drawArm(Canvas canvas, ui.Image image, _Rig rig, _Skeleton bones, double h, Offset center, Offset nock) {
    final stance = bones.stance;
    final (shoulder, elbow) = arms[rig.sprite]!;
    Offset at(Offset uv) => center + bones.body.place(bones.local(uv)) * h;
    final root = at(shoulder);
    final relaxed = at(hand);
    final lifted = _smooth(stance.aim * 2.25);
    if (lifted <= 0) return;
    final cheek =
        center + bones.head.place(bones.local(const Offset(.56, .218))) * h - Offset(.042 * stance.release * h, 0);
    final released = rig.battle != null && (rig.pose == HeroPose.strike || rig.pose == HeroPose.windup)
        ? _smooth(BattleFrame(rig.style, rig.battle!.value, art: rig.art).contact / .09)
        : 0.0;
    final target = Offset.lerp(relaxed, Offset.lerp(nock, cheek, released), lifted)!;
    final arm = JointChain(root, target, h * .148, h * .167);
    final crook = at(elbow);
    // The elbow rotates towards the viewer as the hand returns to the jaw.
    final anchor = _smooth(max(stance.pull, released) * 1.35);
    final drawn = arm.end + Offset(-.151 * h, .012 * h);
    final joint = Offset.lerp(crook, Offset.lerp(arm.hinge, drawn, anchor), lifted)!;
    final fold = Path()
      ..moveTo(root.dx - .036 * h, root.dy)
      ..lineTo(crook.dx - .045 * h, crook.dy)
      ..lineTo(relaxed.dx - .042 * h, relaxed.dy + .05 * h)
      ..lineTo(relaxed.dx + .04 * h, relaxed.dy + .025 * h)
      ..lineTo(crook.dx + .042 * h, crook.dy)
      ..lineTo(root.dx + .042 * h, root.dy)
      ..close();
    _cloakFold(canvas, image, fold, h, lifted);
    _sleeve(canvas, image, h, shoulder, elbow, root, joint, .041, lifted);
    _sleeve(canvas, image, h, elbow, hand, joint, arm.end, .033, lifted);
  }

  void paint(Canvas canvas, _Rig rig, double h, _Skeleton bones, Offset center, ui.Image image) {
    final stance = bones.stance;
    Offset at(Offset uv) => center + bones.weapon.place(bones.local(uv)) * h;
    final top = at(upper);
    final bottom = at(lower);
    final grip = at(shelf);
    final resting = Offset.lerp(top, bottom, _unit((grip.dy - top.dy) / (bottom.dy - top.dy)))!;
    final anchor = center + bones.head.place(bones.local(const Offset(.56, .218))) * h;
    final nock = Offset.lerp(resting, anchor, stance.pull)!;
    final line = Paint()
      ..color = Gilt.paper.withValues(alpha: .64 + .30 * stance.pull)
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * .0038;
    canvas.drawPath(
      Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(nock.dx, nock.dy)
        ..lineTo(bottom.dx, bottom.dy),
      line,
    );
    _drawArm(canvas, image, rig, bones, h, center, nock);
    if (rig.battle == null || (rig.pose != HeroPose.windup && rig.pose != HeroPose.strike)) return;
    final frame = BattleFrame(rig.style, rig.battle!.value, art: rig.art);
    final alpha = frame.contact == 0 ? _smooth((frame.draw - .37) / .20) : 1 - _smooth(frame.recovery * 2.8);
    if (alpha <= 0) return;
    // Before release the arrow lies across the shelf. After release, the
    // bow arm can recoil without pulling the arrow off its flight path.
    final shaft = (grip - nock).direction.clamp(-.32, .32) * stance.pull;
    var origin = nock;
    if (frame.arrowFlight > 0) {
      final releaseTime =
          (Dur.windup.inMicroseconds + (Dur.out + Dur.hold).inMicroseconds * BattleFrame.arrowRelease) /
          Dur.swing.inMicroseconds;
      final released = _Skeleton(rig.stanceAt(releaseTime), bones.aspect, shelf, this, null);
      Offset point(Offset uv) => center + released.weapon.place(released.local(uv)) * h;
      final high = point(upper), low = point(lower);
      origin = Offset.lerp(high, low, _unit((point(shelf).dy - high.dy) / (low.dy - high.dy)))!;
    }
    final start = origin + Offset.fromDirection(shaft, .365 * h);
    final path = (rig.bowTarget ?? start + Offset(h * .65, 0)) - start;
    void arrow(double progress, double lift) {
      final tip = start + path * progress - Offset(0, sin(progress * pi) * lift * h);
      final angle = atan2(path.dy - pi * lift * h * cos(progress * pi), max(.1 * h, path.dx));
      canvas.save();
      canvas.translate(tip.dx, tip.dy);
      canvas.rotate(shaft + angle.clamp(-.52, .52) * _smooth(progress / .25));
      canvas.scale(h);
      _drawArrow(canvas, rig.art.tint, alpha);
      canvas.restore();
    }

    arrow(frame.arrowFlight, rig.art.arc);
    if (rig.art == CombatArt.windrunner && frame.arrowFlight > .12) {
      arrow((frame.arrowFlight - .12) / .88, -.046);
    }
  }
}

void _drawArrow(Canvas canvas, Color tint, double alpha) {
  final paint = Paint()
    ..color = const Color(0xff382118).withValues(alpha: alpha)
    ..strokeWidth = .013;
  canvas.drawLine(const Offset(-.365, 0), Offset.zero, paint);
  paint
    ..color = Gilt.light.withValues(alpha: alpha)
    ..strokeWidth = .005;
  canvas.drawLine(const Offset(-.365, -.002), Offset.zero, paint);
  paint.color = tint.withValues(alpha: alpha);
  for (final x in [-.30, -.326]) {
    canvas.drawLine(Offset(x, 0), Offset(x - .036, -.014), paint);
    canvas.drawLine(Offset(x, 0), Offset(x - .036, .014), paint);
  }
  final tip = Path()
    ..moveTo(0, 0)
    ..lineTo(-.052, -.02)
    ..lineTo(-.04, 0)
    ..lineTo(-.052, .02)
    ..close();
  canvas.drawPath(tip, paint..color = Gilt.paper.withValues(alpha: alpha));
  canvas.drawPath(
    tip,
    paint
      ..style = PaintingStyle.stroke
      ..color = const Color(0xff573724).withValues(alpha: alpha),
  );
}

/// Per-painting aspect, hand, emission point and (for shafts) lower end.
/// Coordinates are fractions of the source texture. Only full-length staves
/// pivot on the ground. Sceptres, the flask and books travel with the hand.
class _Focus {
  final double aspect, x, y, gemX, gemY;
  final double? endX, endY, crown;
  final bool isFlask;
  const _Focus(this.aspect, this.x, this.y, this.gemX, this.gemY, [this.endX, this.endY, this.crown]) : isFlask = false;
  const _Focus.flask(this.aspect, this.x, this.y, this.gemX, this.gemY)
    : isFlask = true,
      endX = null,
      endY = null,
      crown = null;

  static const grips = {
    'mage': _Focus(.6537, .7696, .3957, .8632, .1295, .6211, .9856, .733),
    'f-mage': _Focus(.5772, .8553, .295, .8864, .1475, .7181, .9245, .782),
    'wizard': _Focus(.6806, .8065, .3381, .8753, .1043, .7008, .9173, .767),
    'f-wizard': _Focus(.5988, .8304, .3417, .8845, .1547, .7403, .9568, .754),
    'bishop': _Focus(.6846, .7942, .3669, .8415, .1259, .7049, .9496, .686),
    'f-bishop': _Focus(.5562, .8298, .3993, .8686, .2338, .791, .5, .747),
    'mystic': _Focus(.6941, .8058, .3597, .8783, .0935, .7488, .9137, .753),
    'f-mystic': _Focus(.5149, .8283, .259, .8703, .0899, .7794, .9604, .738),
    'alchemist': _Focus(.5872, .8185, .3633, .8553, .1223, .7573, .8022, .714),
    'f-alchemist': _Focus.flask(.4849, .8783, .241, .8709, .2014),
    'battlemage': _Focus(.6801, .8068, .3525, .8597, .1187, .7645, .5288, .734),
    'f-battlemage': _Focus(.5152, .8491, .3741, .8771, .1978, .8352, .554, .759),
    'archmage': _Focus(.7415, .7717, .3849, .8541, .1331, .6892, .964, .724),
    'f-archmage': _Focus(.5922, .8584, .3381, .8705, .1331, .7976, .964, .769),
    'elder': _Focus(.6779, .7865, .3381, .8502, .0863, .7176, .8597, .709),
    'f-elder': _Focus(.5783, .867, .3561, .8794, .0971, .8359, .9568, .764),
    'sage': _Focus(.6742, .8254, .3345, .8735, .1151, .7241, .8597, .731),
    'f-sage': _Focus(.5104, .8594, .3237, .8665, .1619, .8171, .9209, .754),
    'oracle': _Focus(.6548, .7692, .3885, .8351, .1259, .6538, .982, .658),
    'f-oracle': _Focus(.5255, .8286, .295, .8491, .1115, .7738, .964, .712),
    'chronomancer': _Focus(.6713, .7733, .3957, .8429, .1295, .6661, .982, .674),
    'f-chronomancer': _Focus(.5619, .7561, .3345, .8201, .1475, .628, .9496, .7),
    'scribe': _Focus(.5618, .7113, .3561, .8009, .2482),
    'f-scribe': _Focus(.4157, .751, .3885, .8375, .3022),
    'enchanter': _Focus(.6283, .6946, .3813, .8206, .295),
    'f-enchanter': _Focus(.5217, .7896, .3561, .8586, .2662),
    'runekeeper': _Focus(.6349, .772, .3813, .8513, .2626),
    'f-runekeeper': _Focus(.5472, .7826, .3741, .8287, .2878),
    'loremaster': _Focus(.6482, .8163, .3849, .8718, .259),
    'f-loremaster': _Focus(.5372, .7076, .3885, .721, .3094),
    'lexicon': _Focus(.7134, .732, .3849, .8076, .2518),
    'f-lexicon': _Focus(.4675, .8232, .3741, .8232, .2842),
    'archivist': _Focus(.6373, .7032, .3705, .8048, .2338),
    'f-archivist': _Focus(.4488, .8286, .3813, .8206, .2986),
    'polymath': _Focus(.7008, .695, .3957, .8028, .2518),
    'f-polymath': _Focus(.5323, .8581, .3885, .8852, .3273),
  };

  Offset local(double u, double v) => Offset((u - .5) * aspect, v);
  Offset get grip => local(x, y);
  Offset get gem => local(gemX, gemY);
  bool get planted => (endY ?? 0) > .75;

  double weight(double u, double v) {
    // The chin and hat often share a mesh row with the crystal or pages.
    // Keep the head on the neck, fading to the held object across the gap.
    if (endX == null) {
      if (isFlask) {
        return _smooth((u - .71) / .07) * (1 - _smooth((v - .283) / .115));
      }
      final clear = max(_smooth((v - .185) / .075), _smooth((u - .711) / .081));
      // Keep the painted fingers and both covers together. Spread the
      // remaining displacement down the sleeve, away from the face.
      final edge = min(x, gemX) - .12;
      return clear *
          _smooth((u - edge + .16) / .16) *
          _smooth((v - gemY + .115) / .075) *
          (1 - _smooth((v - y - .022) / .11));
    }
    final axis = v < y ? x + (gemX - x) * _unit((y - v) / (y - gemY)) : x + (endX! - x) * _unit((v - y) / (endY! - y));
    // The edge of each finial is measured in the transparent gap beside
    // the hat. Carry its entire silhouette on one rigid transform.
    final ornament = _smooth((u - crown! + .024) / .024);
    final shaft = 1 - _smooth(((u - axis).abs() - .052) / .119);
    final blend = _smooth((v - gemY - .075) / .103);
    final tail = planted ? 1.0 : 1 - _smooth((v - endY!) / .08);
    return tail * (ornament + (shaft - ornament) * blend);
  }
}

/// Both the mesh and the effects layer sample the same cast. The light follows
/// the object until release. After release the projectile has its own origin.
class SpellCast {
  final _Bone _prop;
  final Offset focus, origin;
  final double flight, strength;
  const SpellCast._(this._prop, this.focus, this.origin, this.flight, this.strength);

  factory SpellCast(String sprite, BattleFrame frame) {
    final item = _Focus.grips[sprite]!;
    final book = frame.style == FightingStyle.book;
    final art = frame.art ?? CombatArt.of(sprite.replaceFirst('f-', ''));
    final (load, strike) = art.beats;
    final release = (book ? .16 : .22) + art.delay * .28;
    final flight = _unit((frame.contact - release) / (1 - release));

    _Bone pose(double back, double drive) {
      final arc = 4 * back * drive;
      if (item.planted) {
        final foot = item.local(item.endX!, item.endY!);
        final turn = -(.036 + load.lift * .24) * back + (.066 + strike.reach * .40) * drive;
        return _Bone(foot, foot, turn);
      }
      final grip = item.grip;
      final lift = ((book ? .01 : .024) + load.lift * .24) * back + .012 * arc + .008 * drive;
      final reach = (.033 + strike.reach * .29) * drive + (book ? .014 : -.012) * back;
      final turn = book ? -.065 * back + .115 * drive : -.13 * back + .23 * drive;
      return _Bone(grip, grip + Offset(reach, -lift), turn);
    }

    final prop = pose(frame.draw, frame.drive);
    final focus = prop.place(item.gem);
    final atRelease = BattleFrame._castDrive(release, frame.art?.delay ?? .16);
    final origin = flight == 0 ? focus : pose(1 - atRelease, atRelease).place(item.gem);
    return SpellCast._(prop, focus, origin, flight, _smooth((frame.draw + frame.drive) / .35));
  }
}
