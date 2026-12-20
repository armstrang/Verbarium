part of 'pixel.dart';

/// Coordinates in the cropped texture, before it is scaled for the stage.
/// The head and butt share a rigid transform, even where the shaft crosses a boot.
class _Haft {
  final double x, y, tipX, tipY, width, butt;
  final bool banner;
  final double? foot;
  const _Haft(this.x, this.y, this.tipX, this.tipY, this.width, {this.butt = 0, this.banner = false, this.foot});

  bool get reverse => tipY > y;
  bool get farHand => x < .50;
  double get top => reverse ? y : tipY;
  double get bottom => reverse ? tipY : max(y, butt);
  double angle(double aspect) => atan2((y - tipY), (tipX - x) * aspect);

  (double, double) edges(double row) {
    final t = (row - y) / (tipY - y);
    final axis = t < 0 && foot != null ? x + (foot! - x) * (row - y) / (butt - y) : x + (tipX - x) * t;
    final flare = _smooth((t - .28) / .36);
    final shaft = min(width, .042);
    final half = shaft + (width - shaft) * flare;
    final flag = (banner && t > .01) || (!reverse && x > .66 && t > .18 && width > .05);
    return (_unit(axis - half), flag ? 1.0 : _unit(axis + half));
  }

  static const grips = {
    'guardian': _Haft(.811, .41, .973, 0, .105, butt: .99, foot: .614),
    'f-guardian': _Haft(.825, .341, .821, 0, .08, butt: .96, banner: true),
    'sentinel': _Haft(.91, .343, .905, 0, .081, butt: .973),
    'f-sentinel': _Haft(.821, .33, .82, 0, .077, butt: .97, banner: true),
    'warden': _Haft(.841, .38, .957, 0, .094, butt: .94, foot: .734),
    'f-warden': _Haft(.852, .33, .875, 0, .093, butt: .95, banner: true),
    'bulwark': _Haft(.843, .439, .93, 0, .11, butt: .881, foot: .766),
    'f-bulwark': _Haft(.84, .35, .84, 0, .161, butt: .916, banner: true),
    'conqueror': _Haft(.818, .4, .927, 0, .125, butt: .94, banner: true, foot: .722),
    'f-conqueror': _Haft(.846, .346, .893, 0, .084, butt: .926, banner: true),
    'nightwatch': _Haft(.837, .404, .938, 0, .097, butt: 1, banner: true, foot: .74),
    'f-nightwatch': _Haft(.90, .301, .948, .006, .09, butt: .965, foot: .81),
    'peasant': _Haft(.855, .32, .818, .116, .098, butt: 1, foot: .959),
    'f-peasant': _Haft(.895, .27, .889, .115, .084, butt: .984, foot: .96),
    'monk': _Haft(.855, .349, .961, 0, .056, butt: .992, foot: .688),
    'f-monk': _Haft(.898, .29, .947, .052, .048, butt: .96),

    'cleric': _Haft(.789, .345, .892, 0, .132, butt: .47),
    'f-cleric': _Haft(.82, .26, .82, .033, .163, butt: .972),
    'paladin': _Haft(.784, .343, .898, 0, .14, butt: .474),
    'f-paladin': _Haft(.864, .295, .878, .033, .143, butt: .46),
    'warlord': _Haft(.811, .36, .885, .014, .135, butt: .49),
    'f-warlord': _Haft(.839, .36, .878, .125, .137, butt: .87),
    'templar': _Haft(.793, .35, .857, 0, .143, butt: .52),
    'f-templar': _Haft(.828, .31, .84, 0, .139, butt: .945),
    'inquisitor': _Haft(.81, .38, .89, .028, .143, butt: .54),
    'f-inquisitor': _Haft(.863, .26, .897, .023, .109, butt: .934),
    'ironclad': _Haft(.801, .34, .858, 0, .153, butt: .48),
    'f-ironclad': _Haft(.876, .45, .851, .91, .121),
    'paragon': _Haft(.773, .373, .895, 0, .169, butt: .55),
    'f-paragon': _Haft(.817, .51, .883, .316, .154, butt: .942),
    'berserker': _Haft(.745, .36, .832, 0, .163, butt: .493),
    'f-berserker': _Haft(.398, .512, .153, .887, .16),

    'scout': _Haft(.752, .39, .94, .257, .066),
    'f-scout': _Haft(.91, .465, .793, .675, .05),
    'rogue': _Haft(.907, .302, .958, .121, .071),
    'f-rogue': _Haft(.367, .532, .255, .696, .046),
    'nightblade': _Haft(.908, .347, .929, .065, .073),
    'f-nightblade': _Haft(.48, .592, .576, .765, .039),
    'assassin': _Haft(.892, .372, .932, .113, .076),
    'f-assassin': _Haft(.359, .554, .216, .714, .048),
    'trickster': _Haft(.854, .359, .982, .145, .057),
    'f-trickster': _Haft(.356, .596, .432, .751, .035),
    'phantom': _Haft(.894, .294, .988, .073, .056),
    'f-phantom': _Haft(.871, .441, .791, .63, .036),

    'f-crusader': _Haft(.865, .43, .851, .966, .04),
    'f-blademaster': _Haft(.854, .482, .618, .973, .041),
    'f-justicar': _Haft(.867, .538, .884, .987, .036),
    'f-champion': _Haft(.837, .465, .848, .95, .042),
    'f-spellblade': _Haft(.883, .41, .806, .966, .04),
    'f-sovereign': _Haft(.609, .549, .606, .979, .034),
    'f-fogbreaker': _Haft(.881, .417, .74, .975, .045),
  };
}

/// Limbs and arrow shelf measured on each bow. The moving mesh and the
/// string sample exactly the same points, including on the return stroke.
class _Bow {
  static const drawLength = .316;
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
  void paint(Canvas canvas, _Rig rig, double h, double pull, Offset Function(double, double) point) {
    if (h <= 0) return;
    final top = point(upper.dx, upper.dy);
    final bottom = point(lower.dx, lower.dy);
    final grip = point(shelf.dx, shelf.dy);
    final resting = (top.dx + bottom.dx) * .5;
    final nock = Offset(resting + (grip.dx - drawLength * h - resting) * pull, grip.dy);
    final line = Paint()
      ..color = Gilt.paper.withValues(alpha: .58 + .42 * pull)
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * .005;
    canvas.drawPath(
      Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(nock.dx, nock.dy)
        ..lineTo(bottom.dx, bottom.dy),
      line,
    );
    if (rig.battle == null || (rig.pose != HeroPose.windup && rig.pose != HeroPose.strike)) return;
    final frame = BattleFrame(rig.style, rig.battle!.value, art: rig.art);
    final alpha = frame.contact == 0 ? min(1.0, frame.draw * 3) : max(0.0, 1 - frame.recovery * 2.7);
    if (alpha <= 0) return;
    // Both phases use the same nock. At release the arrow is still attached
    // to the relaxed string, and its tail clears the bow as it flies.
    final start = nock + Offset(.422 * h, 0);
    final path = (rig.bowTarget ?? start + Offset(h * .65, 0)) - start;
    void arrow(double progress, double lift) {
      final tip = start + path * progress - Offset(0, sin(progress * pi) * lift * h);
      final angle = atan2(path.dy - pi * lift * h * cos(progress * pi), path.dx + h * .25);
      canvas.save();
      canvas.translate(tip.dx, tip.dy);
      canvas.rotate(angle.clamp(-.43, .43) * _smooth(progress / .25));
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
    ..color = tint.withValues(alpha: alpha)
    ..strokeWidth = .021;
  canvas.drawLine(const Offset(-.414, 0), Offset.zero, paint);
  paint
    ..color = Colors.white.withValues(alpha: alpha)
    ..strokeWidth = .008;
  canvas.drawLine(const Offset(-.425, 0), Offset.zero, paint);
  for (final x in [-.34, -.375]) {
    canvas.drawLine(Offset(x, 0), Offset(x - .046, -.022), paint);
    canvas.drawLine(Offset(x, 0), Offset(x - .046, .022), paint);
  }
  canvas.drawPath(
    Path()
      ..moveTo(.012, 0)
      ..lineTo(-.075, -.034)
      ..lineTo(-.058, 0)
      ..lineTo(-.075, .034)
      ..close(),
    paint,
  );
}
