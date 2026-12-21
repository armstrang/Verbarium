part of 'fx.dart';

/// Affinities belong to the job, so an avatar or equipment change keeps its
/// spell. The first school leads the projectile, the others arrive in order.
enum SpellElement {
  water(Color(0xff158aff), Color(0xff90faff), Icons.water_drop_rounded),
  fire(Color(0xffff491c), Color(0xffffdc62), Icons.local_fire_department_rounded),
  air(Color(0xff20dcac), Color(0xffb9fff0), Icons.air_rounded),
  earth(Color(0xffbb682c), Color(0xffffc378), Icons.landscape_rounded),
  dark(Color(0xff8935fb), Color(0xffe4abff), Icons.dark_mode_rounded),
  light(Color(0xffffba28), Color(0xfffff6be), Icons.wb_sunny_rounded);

  final Color body, edge;
  final IconData icon;
  const SpellElement(this.body, this.edge, this.icon);

  String get label => switch (this) {
    water => tr('Air', 'Water', 'Agua', 'Eau', 'Wasser', 'Água'),
    fire => tr('Api', 'Fire', 'Fuego', 'Feu', 'Feuer', 'Fogo'),
    air => tr('Udara', 'Air', 'Aire', 'Air', 'Luft', 'Ar'),
    earth => tr('Tanah', 'Earth', 'Tierra', 'Terre', 'Erde', 'Terra'),
    dark => tr('Gelap', 'Dark', 'Oscuridad', 'Ténèbres', 'Dunkelheit', 'Trevas'),
    light => tr('Cahaya', 'Light', 'Luz', 'Lumière', 'Licht', 'Luz'),
  };
}

const spellElements = <CombatArt, List<SpellElement>>{
  CombatArt.scribe: [SpellElement.water],
  CombatArt.mage: [SpellElement.fire],
  CombatArt.wizard: [SpellElement.air],
  CombatArt.bishop: [SpellElement.light],
  CombatArt.enchanter: [SpellElement.dark],
  CombatArt.mystic: [SpellElement.water],
  CombatArt.runekeeper: [SpellElement.earth],
  CombatArt.lexicon: [SpellElement.air],
  CombatArt.oracle: [SpellElement.light],
  CombatArt.loremaster: [SpellElement.dark, SpellElement.water],
  CombatArt.alchemist: [SpellElement.fire, SpellElement.water],
  CombatArt.archivist: [SpellElement.water, SpellElement.earth],
  CombatArt.battlemage: [SpellElement.earth, SpellElement.fire],
  CombatArt.archmage: [SpellElement.fire, SpellElement.dark],
  CombatArt.elder: [SpellElement.earth, SpellElement.light],
  CombatArt.chronomancer: [SpellElement.dark, SpellElement.air],
  CombatArt.sage: [SpellElement.light, SpellElement.water, SpellElement.air],
  CombatArt.polymath: SpellElement.values,
};

class SpellAffinities extends StatelessWidget {
  final CombatArt art;
  final Color color;
  const SpellAffinities(this.art, {required this.color, super.key});

  @override
  Widget build(BuildContext context) {
    final elements = spellElements[art];
    if (elements == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 9,
        runSpacing: 3,
        children: [
          for (final e in elements)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(e.icon, size: 15, color: color.computeLuminance() > .5 ? e.edge : e.body),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(e.label, style: T.body(13, color, w: FontWeight.w700)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Runs from the actual hit callback, independently of the hero's shorter
/// recovery. A new answer discards this layer with the old hit key.
class SpellImpact extends CustomPainter {
  final CombatArt art;
  final Offset target;
  final double scale, t;
  final bool critical;
  const SpellImpact(this.art, this.target, this.scale, this.t, {this.critical = false});

  @override
  void paint(Canvas canvas, Size size) {
    if (scale <= 0 || t < 0 || t >= 1) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(target.dx, target.dy);
    canvas.scale(scale * (critical ? 1.1 : 1));
    _SpellPaint(canvas, art).impact(t);
    canvas.restore();
  }

  @override
  bool shouldRepaint(SpellImpact old) =>
      t != old.t || target != old.target || art != old.art || scale != old.scale || critical != old.critical;
}

/// All lengths are in hero widths. Particles are functions of time and index,
/// so dropped frames, replay and different refresh rates give the same pose.
class _SpellPaint {
  final Canvas c;
  final CombatArt art;
  final List<SpellElement> elements;
  final ink = Paint();
  final pen = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  static const white = Color(0xfffffcf0), night = Color(0xff170a34);
  static const tau = 2 * pi;
  _SpellPaint(this.c, this.art) : elements = spellElements[art]!;

  double unit(double x) => x.clamp(0.0, 1.0);
  double ease(double x) => 1 - (1 - unit(x)) * (1 - unit(x));
  Paint fill(Color color, double a) => ink..color = color.withValues(alpha: unit(a));
  Paint line(Color color, double a, double w) => pen
    ..strokeWidth = w
    ..color = color.withValues(alpha: unit(a));

  void glow(Offset p, double r, Color color, double a) {
    if (r <= 0 || a <= 0) return;
    final rect = Rect.fromCircle(center: p, radius: r);
    c.drawCircle(
      p,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: unit(a)),
            color.withValues(alpha: .34 * unit(a)),
            color.withValues(alpha: 0),
          ],
          stops: const [0, .45, 1],
        ).createShader(rect),
    );
  }

  void star(Offset p, double r, Color color, double a) {
    final path = Path()..moveTo(p.dx, p.dy - r);
    for (final d in [Offset(r * .72, 0), Offset(0, r), Offset(-r * .72, 0), Offset(0, -r)]) {
      path.quadraticBezierTo(p.dx, p.dy, p.dx + d.dx, p.dy + d.dy);
    }
    c.drawPath(path, fill(color, a));
  }

  void shard(Offset p, double r, double angle, double a) {
    final top = p + Offset.fromDirection(angle, r), bottom = p - Offset.fromDirection(angle, r * .67);
    final wing = Offset.fromDirection(angle + pi / 2, r * .48);
    c.drawPath(
      Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(p.dx + wing.dx, p.dy + wing.dy)
        ..lineTo(bottom.dx, bottom.dy)
        ..close(),
      fill(const Color(0xff663421), a),
    );
    c.drawPath(
      Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(p.dx - wing.dx, p.dy - wing.dy)
        ..lineTo(bottom.dx, bottom.dy)
        ..close(),
      fill(SpellElement.earth.body, a),
    );
    c.drawLine(p - wing, top, line(SpellElement.earth.edge, a, .009));
    c.drawLine(top, p + wing, line(white, a * .78, .005));
  }

  void seal(Offset p, double r, double phase, double a) {
    if (r < .001 || a <= 0) return;
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(phase);
    final color = elements.first.edge;
    c.drawCircle(Offset.zero, r, line(color, .78 * a, .007));
    c.drawCircle(Offset.zero, r * .79, line(color, .54 * a, .004));
    for (var i = 0; i < 12; i++) {
      c.rotate(tau / 12);
      final major = i.isEven;
      c.drawLine(Offset(r * .82, 0), Offset(r * (major ? 1.13 : .97), 0), line(white, a * .87, .005));
      if (major) star(Offset(r, 0), r * .135, elements[i ~/ 2 % elements.length].edge, a);
    }
    final sides = switch (art) {
      CombatArt.chronomancer => 12,
      CombatArt.polymath => 6,
      CombatArt.runekeeper => 4,
      _ => 5,
    };
    final points = [for (var i = 0; i < sides; i++) Offset.fromDirection(i * tau / sides, r * .78)];
    c.drawPath(Path()..addPolygon(points, true), line(color, .76 * a, .006));
    c.restore();
  }

  Offset path(Offset end, double u) {
    final t = switch (art) {
      CombatArt.chronomancer => u + sin(tau * u) * .15,
      CombatArt.archmage || CombatArt.runekeeper => u * u,
      CombatArt.battlemage || CombatArt.lexicon => u * (2 - u),
      _ => u,
    };
    final wave = sin(pi * t);
    final rise = switch (art) {
      CombatArt.mystic || CombatArt.enchanter => .12 * sin(3 * pi * t),
      CombatArt.scribe => .075 * sin(2 * tau * t) * wave,
      CombatArt.archivist => .14 * sin(tau * t),
      CombatArt.archmage => .21 * wave,
      CombatArt.wizard => -.19 * wave,
      _ => art.pitch.clamp(-.16, .22) * wave,
    };
    return end * t - Offset(0, rise);
  }

  void launch(Offset end, BattleFrame frame, SpellCast cast) {
    final t = cast.flight;
    final charge = frame.contact == 0 ? unit((frame.draw - .35) / .65) : 1.0;
    final after = frame.recovery;
    if (charge == 0 || after >= .92) return;
    final fade = 1 - ease(after / .92);
    final tip = path(end, t);
    final focus = (cast.focus - cast.origin) * 1.125;
    final book = frame.style == FightingStyle.book;
    final source = focus + Offset(book ? .095 * charge : 0, 0);
    final power = elements.length;
    final phase = charge * .9 + t * 2 + after * 3;
    glow(focus, .17 * charge, elements.first.body, fade * .59);
    if (book || power > 1) seal(source, (book ? .132 : .108) * charge, phase, fade);
    if (art == CombatArt.oracle || art == CombatArt.runekeeper) {
      seal(end, .28 - .14 * t, -phase, .74 * charge * (1 - t));
    }
    // Flecks shed from the focus keep moving after the bolt has separated.
    for (var i = 0; i < 9; i++) {
      final p = (i * .618 + phase * .19) % 1;
      final d = Offset.fromDirection(i * 2.4 + phase * .46, .045 + .15 * p);
      star(focus + d * charge, .024 * (1 - p), elements[i % power].edge, charge * fade * (1 - p));
    }
    for (var i = 0; i < power; i++) {
      final e = elements[i];
      final angle = tau * i / power;
      final width = power == 1
          ? 1.0
          : power == 2
          ? .78
          : power == 3
          ? .67
          : .44;
      Offset strand(double u) =>
          path(end, u) +
          (power == 1 ? Offset.zero : Offset(.048 * cos(angle + tau * u), .135 * sin(angle + tau * u)) * sin(pi * u));
      if (t > 0) trail(e, strand, t, after, width);
      if (after == 0) {
        final center = power == 1
            ? tip
            : strand(t) + Offset.fromDirection(angle + phase, .055 * charge * (1 - unit(t * 5)));
        final heading = t <= 0 ? 0.0 : (strand(t) - strand(max(0, t - .02))).direction;
        bolt(e, center, .079 * charge * width, heading, phase);
      }
    }
  }

  void trail(SpellElement e, Offset Function(double) strand, double t, double after, double width) {
    final from = max(0.0, t - .65 + after * .94);
    if (from >= t) return;
    final a = 1 - unit(after / .70);
    var previous = strand(from);
    for (int i = 1; i <= 18; i++) {
      final v = i / 18, u = from + (t - from) * v;
      final p = strand(u);
      final w = (.009 + .051 * v) * width;
      c.drawLine(previous, p, line(e.body, .24 * v * a, w * 2.2));
      c.drawLine(previous, p, line(e.body, .89 * v * a, w));
      c.drawLine(previous, p, line(e.edge, .95 * v * a, w * .34));
      if (i % 3 == 0) {
        final angle = (p - previous).direction + (i.isEven ? 1 : -1) * pi / 2;
        final particle = p + Offset.fromDirection(angle, (.025 + .043 * sin(i * 2.7 + t * 7) + after * .18) * width);
        if (e == SpellElement.earth) {
          shard(particle, .027 * width, angle + u * 8, v * a);
        } else {
          star(particle, .023 * width, e.edge, v * a);
        }
      }
      previous = p;
    }
  }

  void bolt(SpellElement e, Offset p, double r, double heading, double phase) {
    if (r <= 0) return;
    glow(p, r * 2.55, e.body, .88);
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(heading);
    c.scale(r);
    const o = Offset.zero;
    switch (e) {
      case SpellElement.water:
        final drop = Path()
          ..moveTo(-1.8, 0)
          ..quadraticBezierTo(.7, -1.85, .96, 0)
          ..quadraticBezierTo(.68, 1.72, -1.8, 0);
        c.drawPath(drop, fill(e.body, 1));
        c.drawPath(drop, line(e.edge, 1, .115));
        c.drawOval(const Rect.fromLTWH(-.15, -.53, .64, .29), fill(white, .95));
      case SpellElement.fire:
        for (final sign in [-1.0, 1.0]) {
          final flame = Path()
            ..moveTo(-2.45, sign * .79)
            ..cubicTo(-1.1, sign * .88, -.1, sign * 1.94, 1, 0)
            ..quadraticBezierTo(.19, -sign * .64, -.84, 0)
            ..close();
          c.drawPath(flame, fill(e.body, .96));
        }
        c.drawOval(const Rect.fromLTWH(-1.32, -.6, 2.19, 1.2), fill(e.edge, 1));
        c.drawOval(const Rect.fromLTWH(-.72, -.36, 1.46, .72), fill(white, 1));
      case SpellElement.air:
        for (var i = 0; i < 3; i++) {
          c.translate(-.5, 0);
          c.drawPath(
            Path()
              ..moveTo(.25, -1.6)
              ..quadraticBezierTo(2.6, 0, .25, 1.6)
              ..quadraticBezierTo(1.84, 0, .25, -1.6),
            fill(i == 0 ? white : e.edge, 1 - i * .17),
          );
        }
      case SpellElement.earth:
        shard(o, 1.4, 0, 1);
      case SpellElement.dark:
        c.drawCircle(o, 1, fill(night, 1));
        c.drawCircle(o, .95, line(e.edge, .97, .11));
        c.rotate(phase);
        c.drawOval(const Rect.fromLTWH(-1.68, -.4, 3.36, .8), line(e.edge, .95, .105));
      case SpellElement.light:
        c.rotate(phase);
        star(o, 1.8, white, 1);
        c.rotate(pi / 4);
        star(o, 1.16, e.edge, 1);
    }
    c.restore();
  }

  void impact(double t) {
    final count = elements.length;
    final flash = 1 - ease(t / .32);
    glow(Offset.zero, .43 + .15 * t, elements.first.body, .88 * (1 - t));
    if (count > 1) {
      seal(Offset.zero, .20 + .23 * ease(t * 2), -t * pi, .83 * (1 - t * t));
    }
    if (count == 6) {
      // Six satellites bloom around a single point rather than covering the
      // opponent with six full-screen effects.
      radiance(SpellElement.light, t);
      final radius = .39 * ease(t * 2.8);
      final a = 1 - t * t;
      for (final (i, e) in elements.indexed) {
        final angle = i * tau / 6 + 1.26 * t;
        final p = Offset.fromDirection(angle, radius);
        final ring = Rect.fromCircle(center: Offset.zero, radius: radius);
        c.drawArc(ring, angle - .88, .88, false, line(e.body, .8 * a, .029));
        c.drawArc(ring, angle - .69, .69, false, line(e.edge, a, .009));
        c.drawLine(Offset.zero, p, line(e.body, .67 * a, .012));
        c.drawCircle(p, .085 * a, fill(night, .83 * a));
        c.drawCircle(p, .085 * a, line(e.edge, a, .008));
        bolt(e, p, .060 * a, angle, t * 3);
      }
    } else {
      for (final (i, e) in elements.indexed) {
        final delay = i * .135;
        if (t < delay) continue;
        final u = (t - delay) / (1 - delay);
        switch (e) {
          case SpellElement.water:
            splash(e, u);
          case SpellElement.fire:
            flames(e, u);
          case SpellElement.air:
            cyclone(e, u);
          case SpellElement.earth:
            rupture(e, u);
          case SpellElement.dark:
            eclipse(e, u);
          case SpellElement.light:
            radiance(e, u);
        }
      }
    }
    if (flash > 0) {
      glow(Offset.zero, .29 * flash, white, .94);
      star(Offset.zero, .33 * flash, white, flash);
    }
  }

  void splash(SpellElement e, double t) {
    final a = 1 - t * t;
    for (var j = 0; j < 2; j++) {
      final v = unit((t - .17 * j) / .83);
      if (v == 0) continue;
      final r = .42 * ease(v);
      final ring = Rect.fromCenter(center: Offset(0, .07 + v * .32), width: 2 * r, height: .49 * r);
      c.drawOval(ring, line(e.body, 1 - v, .034));
      c.drawOval(ring, line(e.edge, a, .012));
    }
    for (var i = 0; i < 15; i++) {
      final side = i.isEven ? 1.0 : -1.0;
      final vx = side * (.08 + .43 * ((i * .618) % 1));
      final vy = .65 + .97 * ((i * .391) % 1);
      Offset at(double u) => Offset(vx * ease(u * 1.25), 1.77 * u * u - vy * u);
      final p = at(t);
      // Drops dissolve as they fall back through the ripples.
      final opacity = a * (1 - unit((p.dy - .28) / .15));
      final tail = at(max(0, t - .14));
      c.drawLine(tail, p, line(e.body, .89 * opacity, .042));
      c.drawLine(tail, p, line(e.edge, .98 * opacity, .012));
      c.drawCircle(p, .024 * a, fill(e.edge, opacity));
      c.drawCircle(p - const Offset(.006, .007), .01 * a, fill(white, opacity));
    }
  }

  void flames(SpellElement e, double t) {
    final a = 1 - t * t;
    final lift = ease(t * 3);
    for (var i = 0; i < 7; i++) {
      final x = (i - 3) * .063;
      final y = .16 - .22 * t;
      final h = (.51 - .068 * (i - 3).abs() + .06 * sin(i * 4 + 17 * t)) * lift;
      final wave = .088 * sin(11 * t + i);
      final flame = Path()
        ..moveTo(x - .078, y)
        ..cubicTo(x - .11, y - h * .48, x + wave, y - h * .65, x + wave * .44, y - h)
        ..cubicTo(x + wave + .08, y - h * .6, x + .13, y - h * .45, x + .078, y)
        ..quadraticBezierTo(x, y + .1, x - .078, y);
      final rect = Rect.fromLTWH(x - .11, y - h, .22, h + .1);
      c.drawPath(
        flame,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              e.body.withValues(alpha: .94 * a),
              e.edge.withValues(alpha: .76 * a),
              e.body.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }
    glow(Offset(0, .035 - .15 * t), .24, e.edge, a * .94);
    for (var i = 0; i < 19; i++) {
      final v = (i * .618) % 1;
      final p = Offset((v - .5) * .81 * ease(t * 3), .16 - t * (.33 + .52 * ((i * .37) % 1)));
      c.drawLine(
        p,
        p + Offset(.017 * sin(i + t * 8), .025 + .041 * v),
        line(i.isEven ? white : e.edge, a, .009 + .008 * v),
      );
    }
  }

  void cyclone(SpellElement e, double t) {
    final a = 1 - t * t;
    for (var i = 0; i < 5; i++) {
      final v = (i + t) / 5;
      final r = (.14 + .30 * v) * ease(t * 4);
      final center = Offset(.06 * sin(i * .94 + 6 * t), .39 - .71 * v - .18 * t);
      final oval = Rect.fromCenter(center: center, width: r * 2, height: r * .59);
      final angle = t * tau * 1.65 + i * 1.42;
      c.drawArc(oval, angle, pi * 1.6, false, line(e.body, .52 * a, .039));
      c.drawArc(oval, angle + .32, pi * 1.45, false, line(e.edge, .94 * a, .015));
      c.drawArc(oval, angle + .59, pi * .75, false, line(white, a, .007));
      star(center + Offset(cos(angle) * r, sin(angle) * r * .295), .039, white, a);
    }
  }

  void rupture(SpellElement e, double t) {
    final a = 1 - t * t;
    final rise = ease(t * 3.4) * (1 - ease((t - .63) / .37));
    final floor = Offset(0, .36);
    glow(floor, .39, e.body, a * .96);
    for (var i = -2; i <= 2; i++) {
      final p = floor + Offset(.12 * i, .012 * (i % 2));
      final tip = p + Offset(i * .058, -(.55 - .122 * i.abs()) * rise);
      final base = p + const Offset(.085, 0);
      final left = p - const Offset(.085, 0);
      c.drawPath(Path()..addPolygon([left, tip, base], true), fill(const Color(0xff593222), a));
      c.drawPath(Path()..addPolygon([left, tip, p], true), fill(e.body, a));
      c.drawLine(left, tip, line(e.edge, a, .013));
      c.drawLine(tip, base, line(white, .78 * a, .005));
    }
    for (var i = 0; i < 13; i++) {
      final speed = .4 + .86 * ((i * .68) % 1);
      final p = Offset(.84 * ((i * .618) % 1 - .5) * ease(t * 2), .11 - speed * t + 1.1 * t * t);
      shard(p, .031 + .038 * ((i * .43) % 1), 2 * i + 8 * t, a);
    }
  }

  void eclipse(SpellElement e, double t) {
    final a = 1 - t * t;
    final r = .225 * ease(t * 4) * (1 - ease((t - .57) / .43));
    glow(Offset.zero, r * 1.85, e.body, a);
    c.drawCircle(Offset.zero, r, fill(night, .90 * a));
    c.drawCircle(Offset.zero, r, line(e.edge, a, .009));
    for (var i = 0; i < 5; i++) {
      final angle = tau * i / 5 + t * 5;
      final tip = Offset.fromDirection(angle, r + .27 * (1 - t));
      final control = Offset.fromDirection(angle + 1.18, r + .19 * (1 - t));
      final end = Offset.fromDirection(angle + 2.16, r * .89);
      c.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy),
        line(e.body, .78 * a, .026),
      );
      star(tip, .042, e.edge, a);
    }
    c.save();
    c.rotate(-.38 + t * .8);
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 3.7, height: r * .85), line(e.edge, a, .013));
    c.restore();
  }

  void radiance(SpellElement e, double t) {
    final a = 1 - t * t;
    final radius = .34 * ease(t * 3.6);
    glow(Offset.zero, .38, e.edge, .83 * a);
    c.drawCircle(Offset.zero, radius, line(e.edge, a, .012));
    for (var i = 0; i < 12; i++) {
      final angle = i * tau / 12;
      final p = Offset.fromDirection(angle, radius + .08 * t);
      c.drawLine(p * .45, p * (i.isEven ? 1.25 : .95), line(e.body, .71 * a, .018));
      star(p, .031, e.edge, a);
    }
    c.save();
    c.rotate(-.17);
    for (var i = -1; i <= 1; i++) {
      final x = i * .126;
      final w = i == 0 ? .079 : .032;
      final rect = Rect.fromLTRB(x - w, -.69, x + w, .44);
      c.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              e.body.withValues(alpha: 0),
              white.withValues(alpha: a * .94),
              e.edge.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
      star(Offset(x, .31 - .83 * ease(t)), w * 1.28, white, a);
    }
    c.restore();
  }
}
