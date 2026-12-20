part of 'pixel.dart';

/// Garb.arm identifies the weapon painted into the costume. Equipment upgrades
/// change its metal, not the way the character handles it.
enum FightingStyle {
  stick,
  sword,
  spear,
  bow,
  dagger,
  staff,
  mace,
  book;

  static FightingStyle of(Garb garb) => values[garb.arm];

  bool get ranged => this == bow || this == staff || this == book;

  bool get pole => this == stick || this == spear || this == staff || this == mace;

  double get leap => switch (this) {
    mace => .095,
    sword => .068,
    stick => .045,
    dagger => .027,
    _ => 0,
  };
}

double _unit(double t) => t.clamp(0.0, 1.0);

double _smooth(double t) {
  final v = _unit(t);
  return v * v * (3 - 2 * v);
}

/// One clock drives the feet, the upper body and the trail. Dur.out ends at
/// touchdown. The tip reaches the enemy after Dur.hold, exactly at the hit cue.
class BattleFrame {
  final FightingStyle style;
  final CombatArt? art;
  final double draw, drive, travel, contact, recovery, recoil;

  BattleFrame._(this.style, this.art, this.draw, this.drive, this.travel, this.contact, this.recovery, this.recoil);

  factory BattleFrame(FightingStyle style, double time, {bool hurt = false, CombatArt? art}) {
    if (hurt) {
      final kick = _smooth(time / .18) * (1 - _smooth((time - .18) / .82));
      return BattleFrame._(style, art, 0, 0, 0, 0, 0, kick);
    }
    final elapsed = time * Dur.swing.inMicroseconds - Dur.windup.inMicroseconds;
    final lift = _unit(elapsed / Dur.out.inMicroseconds);
    final pace = _unit(lift + ((art?.pivot ?? .5) - .5) * lift * (lift - 1) * 2);
    final travel = switch (style) {
      FightingStyle.dagger => 1 - pow(1 - pace, 3).toDouble(),
      FightingStyle.mace => pace * pace,
      _ => _smooth(pace),
    };
    final contact = _unit(elapsed / (Dur.out + Dur.hold).inMicroseconds);
    final recovery = _unit((elapsed - (Dur.out + Dur.hold).inMicroseconds) / Dur.returnStep.inMicroseconds);
    final draw = _smooth(1 + elapsed / Dur.windup.inMicroseconds) * (1 - _smooth(contact * 2));
    final delay = art?.delay ?? .16;
    final release = style.ranged ? _smooth(contact * 2.5) : _smooth((contact - delay) / (1 - delay));
    final drive = release * (1 - _smooth(recovery));
    return BattleFrame._(style, art, draw, drive, travel, contact, recovery, 0);
  }

  static const arrowRelease = .24;
  double get stringPull => draw * (1 - _smooth(contact / arrowRelease));
  double get arrowFlight => _unit((contact - arrowRelease) / (1 - arrowRelease));

  Offset offset(double distance, double height) {
    if (recoil > 0) return Offset(-min(14.0, height * .13) * recoil, 0);
    if (style.ranged || art?.planted == true || recovery >= 1) return Offset.zero;
    final advance = travel * (1 - _smooth(recovery));
    final hop = sin(pi * travel) + .48 * sin(pi * recovery);
    return Offset(distance * advance - height * .045 * draw, -height * (art?.hop ?? style.leap) * hop);
  }
}

/// Positions live in the illustration's own coordinates, so portraits with a
/// narrow silhouette and wide, caped costumes use the same rig. The last rows
/// of the mesh have zero weight: neither boot skates during a breath.
class _Pin {
  final double x, y, torso, head, hand, hem, shaft, offhand;

  _Pin(this.x, this.y, {bool pole = false})
    : torso = 1 - _smooth((y - .36) / .55),
      head = 1 - _smooth((y - .11) / .18),
      hand = _smooth((x - .68) / .18) * (1 - _smooth((y - .42) / .40)),
      offhand = (1 - _smooth((x - .32) / .21)) * _smooth((y - .18) / .25) * (1 - _smooth((y - .55) / .27)),
      shaft = pole ? _smooth((x + .16 * y - .67) / .16) : 0,
      hem = (1 - _smooth(x / .27)) * _smooth(y / .28) * (1 - _smooth((y - .70) / .22));
}

/// A continuous cycle plus a short action layered over it. The cloth trails
/// the shoulders, the hand leads the swing and the head follows the chest.
class _Stance {
  final double lean, rise, nod, wrist, reach, sweep, flutter, brace, cut, turn, pull, strike;
  final bool farHand;

  const _Stance({
    required this.lean,
    required this.rise,
    required this.nod,
    required this.wrist,
    required this.reach,
    required this.sweep,
    required this.flutter,
    required this.brace,
    required this.cut,
    required this.turn,
    required this.strike,
    required this.pull,
    required this.farHand,
  });

  double dx(_Pin p) {
    final body =
        lean * p.torso * (.80 - p.y) +
        nod * p.head * (.23 - p.y) +
        (farHand ? p.offhand : p.hand) * (reach + sweep * (.38 - p.y)) +
        flutter * p.hem;
    // A pole pivots around its foot. Blend only at the join to the hand.
    final pole = (lean * .8 + reach * .7 + sweep * .48) * (1 - p.y);
    return body + (pole - body) * p.shaft;
  }

  double dy(_Pin p) {
    final body =
        (rise + lean * (p.x - .5) * .55) * p.torso +
        nod * p.head * (p.x - .5) * .42 +
        (farHand ? p.offhand : p.hand) * (wrist + sweep * (p.x - .78) * .55) -
        flutter * p.hem * .42;
    return body + ((rise + wrist * .6) * (1 - p.y) - body) * p.shaft;
  }
}

class _Rig {
  final Animation<double> cycle;
  final Animation<double>? battle;
  final double height;
  final HeroPose pose;
  final FightingStyle style;
  final Listenable ticks;
  final String sprite;

  final CombatArt art;
  final Animation<double> taunt;
  final Offset? bowTarget;

  _Rig(this.cycle, this.battle, this.pose, this.style, this.height, this.sprite, this.art, this.taunt, this.bowTarget)
    : ticks = Listenable.merge([cycle, battle, taunt]);

  _Stance get stance {
    final phase = cycle.value * pi * 2;
    final breath = sin(phase * 2);
    final sway = sin(phase + .35);
    final cloth = sin(phase * 3 - 1.1) + .32 * sin(phase * 5);
    final reading = pose == HeroPose.read;
    final ready = battle != null;
    final cast = style == FightingStyle.staff || style == FightingStyle.book;
    final heavy = style == FightingStyle.mace;
    final attacking = pose == HeroPose.strike || pose == HeroPose.windup || pose == HeroPose.hurt;
    final action = ready && attacking ? BattleFrame(style, battle!.value, hurt: pose == HeroPose.hurt, art: art) : null;
    final (a, b) = art.challenge(taunt.value);
    final first = art._opening, second = art._reply;
    final lean = first.lean * a + second.lean * b;
    final dip = first.dip * a + second.dip * b;
    final tilt = first.nod * a + second.nod * b;
    final lift = (first.lift * a + second.lift * b) * .63;
    final turn = first.turn * a + second.turn * b;
    final guard = first.block * a + second.block * b;
    final back = action?.draw ?? (pose == HeroPose.windup ? 1.0 : 0.0);
    final hit = action?.drive ?? (pose == HeroPose.strike ? 1.0 : 0.0);
    final hurt = action?.recoil ?? (pose == HeroPose.hurt ? 1.0 : 0.0);
    final cheer = !ready && pose == HeroPose.cheer ? 1.0 : 0.0;
    final gesture = pow((1 + sin(phase - .8)) / 2, 5).toDouble();
    final flourish = ready || reading ? 0.0 : gesture;
    final swing = switch (style) {
      FightingStyle.sword => .045,
      FightingStyle.mace => .12,
      FightingStyle.stick => .08,
      FightingStyle.dagger => .18,
      FightingStyle.spear => .05,
      FightingStyle.bow => -.06,
      FightingStyle.staff => .13,
      FightingStyle.book => -.09,
    };
    final haft = _Haft.grips[sprite];
    final farHand = haft?.farHand ?? false;
    final spear = style == FightingStyle.spear;
    final bow = style == FightingStyle.bow;
    final draw = action?.stringPull ?? 0;
    final aim = bow ? max(min(1.0, back + hit), lift * 6) : 0.0;
    final feint = art.feints ? sin(back * pi) * back : 0.0;
    final pitch = ready ? art.pitch : 0.0;
    // Level the spear during anticipation and keep it there through the
    // thrust. A club or blade instead winds back for the cutting stroke.
    final level = action != null && action.contact > 0 ? 1 - _smooth(action.recovery) : back;
    final raise = spear ? 1.06 * level * (1 - _smooth(hit)) : -(heavy ? .36 : .19) * back;
    final step = art.planted ? .21 : .126;
    final uncoil = _smooth(hit);
    final wrist = -.009 * sin(phase * 2 - .8) - lift - (cast ? .028 : .012) * gesture;
    return _Stance(
      lean:
          lean +
          (ready ? .022 : 0) +
          .021 * sway -
          (bow ? .045 : .11) * back +
          (style.ranged ? .068 : step) * hit -
          .16 * hurt +
          feint * .12,
      rise:
          dip -
          .015 * breath +
          (heavy ? .075 : .04) * back +
          .025 * hit +
          .05 * hurt -
          .014 * cheer -
          art.hop * draw * .32,
      nod: tilt + (reading ? .09 : .045) * gesture + .018 * sin(phase * 2 - .55) - .085 * hurt - pitch * hit * .36,
      wrist: wrist - (bow ? .01 : .054) * back + (pitch * .12 - .02) * hit - .09 * cheer - .012 * aim,
      reach:
          .007 * sway +
          (farHand
                  ? .224
                  : spear
                  ? .124
                  : .061) *
              hit +
          .116 * aim -
          .028 * back +
          .043 * turn,
      sweep:
          .026 * sin(phase * 2 - .5) -
          (cast ? .085 : .035) * gesture +
          swing * (hit - back * .52) -
          .12 * cheer +
          (cast ? turn * .45 : 0),
      flutter: .028 * cloth - .038 * hit + .026 * hurt - .039 * lean,
      brace: guard + hurt + back * (art == CombatArt.guardian ? .94 : .36),
      cut: .024 * sin(phase * 2 - .76) + .27 * flourish + turn + (1.37 + pitch) * hit - .12 * back + .16 * hurt,
      turn: turn + .026 * sway + .17 * flourish + raise + .32 * feint,
      strike: uncoil,
      pull: draw,
      farHand: farHand,
    );
  }

  Widget accessory(Widget child, {required double x, required double y, bool guard = false}) {
    final pin = _Pin(x, y);
    return AnimatedBuilder(
      animation: ticks,
      child: child,
      builder: (context, child) {
        final s = stance;
        final block = guard ? s.brace : 0.0;
        return Transform.translate(
          offset: Offset(s.dx(pin) + .048 * block, s.dy(pin) - .095 * block) * height,
          child: Transform.rotate(angle: s.lean + s.sweep * pin.hand - .24 * block, child: child),
        );
      },
    );
  }
}

/// Flutter owns the decoded frame. Keep only the texture mapping and the
/// shader for its lifetime. No extra decode, slices or intermediate bitmaps.
class _LivingArt extends StatefulWidget {
  final ui.Image image;
  final _Rig rig;
  const _LivingArt(this.image, this.rig);

  @override
  State<_LivingArt> createState() => _LivingArtState();
}

class _LivingArtState extends State<_LivingArt> {
  late _Skin skin = _Skin(widget.image, widget.rig);

  @override
  void didUpdateWidget(_LivingArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.image != oldWidget.image ||
        widget.rig.style != oldWidget.rig.style ||
        widget.rig.sprite != oldWidget.rig.sprite) {
      skin.shader.dispose();
      skin = _Skin(widget.image, widget.rig);
    }
  }

  @override
  void dispose() {
    skin.shader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _FigurePainter(skin, widget.rig));
}

/// Hilt, tip height and clear edge in each painting's UV space. Raised
/// blades cut down, resting blades cut up. Swords crossing a robe or boot
/// stay bound to the costume so we never tear a hole in the illustration.
class _Blade {
  final double x, y, tip, edge, tipX;
  const _Blade(this.x, this.y, this.tip, this.edge, this.tipX);

  static const cuts = {
    'blade': _Blade(.785, .365, 0, .729, .986),
    'duelist': _Blade(.795, .26, 0, .775, .955),
    'crusader': _Blade(.875, .318, 0, .824, .89),
    'blademaster': _Blade(.80, .318, 0, .747, .975),
    'spellblade': _Blade(.80, .311, 0, .747, .986),
    'justicar': _Blade(.849, .318, 0, .79, .951),
    'champion': _Blade(.85, .306, 0, .789, .954),
    'sovereign': _Blade(.831, .313, 0, .744, .90),
    'fogbreaker': _Blade(.816, .344, 0, .774, .92),
    'f-blade': _Blade(.902, .436, .94, .84, .86),
    'f-duelist': _Blade(.90, .451, .965, .839, .84),
  };
}

class _Skin {
  static const columns = 12, rows = 16;
  final ui.Image image;
  final _Blade? blade;
  final _Haft? haft;
  final List<int> rigid = [];
  final List<(int, double)> drawHand = [];
  final List<(int, double)> seams = [];
  final ui.ImageShader shader;
  final List<_Pin> pins = [];
  late final Float32List positions, uv;
  late final Uint16List triangles;
  double get aspect => image.width / image.height;

  _Skin(this.image, _Rig rig)
    : blade = _Blade.cuts[rig.sprite],
      haft = _Haft.grips[rig.sprite],
      shader = ui.ImageShader(
        image,
        TileMode.clamp,
        TileMode.clamp,
        Matrix4.identity().storage,
        filterQuality: FilterQuality.medium,
      ) {
    // Insert seams only at the edge of a free blade. Its pixels are rendered
    // once as a rigid piece rotating about the same joint as the mesh.
    final cut = blade;
    final pole = haft;
    final ys = {
      for (int i = 0; i <= rows; i++) i / rows,
      if (cut != null) ...[cut.y, cut.tip],
      if (pole != null) ...[pole.y, pole.top, pole.bottom],
    }.toList()..sort();
    final indices = <int>[];
    if (pole != null) {
      // Duplicate only the column boundaries so a rigid weapon can move
      // independently of the tunic on either side of it.
      for (final band in const [0, 2, 1]) {
        final count = [10, 3, 3][band];
        final rowsInBand = [
          for (final y in ys) ...[
            if (band == 1 && y == pole.top && y > 0) (y, false),
            (y, y >= pole.top && y <= pole.bottom),
            if (band == 1 && y == pole.bottom && y < 1) (y, false),
          ],
        ];
        for (final (y, inside) in rowsInBand) {
          final (left, right) = pole.edges(y.clamp(pole.top, pole.bottom));
          final start = [0.0, left, right][band], end = [left, right, 1.0][band];
          for (int k = 0; k <= count; k++) {
            final i = pins.length;
            final x = start + (end - start) * k / count;
            pins.add(_Pin(x, y));
            if (inside && band == 1) rigid.add(i);
            if (inside && (band == 0 && k == count || band == 2 && k == 0) && right < 1 && left > 0) {
              seams.add((i, (left + right) / 2 - x));
            }
            if (k == count || y == 1 || (band == 1 && (y == pole.top && !inside || y == pole.bottom && inside))) {
              continue;
            }
            final below = i + count + 1;
            indices.addAll([i, i + 1, below, i + 1, below + 1, below]);
          }
        }
      }
    } else {
      final xs = {for (int i = 0; i <= columns; i++) i / columns, if (cut != null) cut.edge}.toList()..sort();
      for (final y in ys) {
        for (final x in xs) {
          final i = pins.length;
          pins.add(_Pin(x, y, pole: rig.style.pole));
          if (x == 1 || y == 1) continue;
          if (cut != null && x >= cut.edge && y >= min(cut.y, cut.tip) && y < max(cut.y, cut.tip)) continue;
          final below = i + xs.length;
          indices.addAll([i, i + 1, below, i + 1, below + 1, below]);
        }
      }
    }
    final bow = _Bow.bows[rig.sprite];
    if (bow != null) {
      for (final (index, p) in pins.indexed) {
        final offset = Offset((p.x - bow.hand.dx) * aspect, p.y - bow.hand.dy);
        final weight = 1 - _smooth((offset.distance - .04) / .226);
        if (weight > 0) drawHand.add((index, weight));
      }
    }
    positions = Float32List(pins.length * 2);
    triangles = Uint16List.fromList(indices);
    uv = Float32List.fromList([
      for (final p in pins) ...[p.x * image.width, p.y * image.height],
    ]);
  }
}

class _FigurePainter extends CustomPainter {
  final _Skin skin;
  final _Rig rig;
  _FigurePainter(this.skin, this.rig) : super(repaint: rig.ticks);

  @override
  void paint(Canvas canvas, Size size) {
    final h = min(size.height, size.width / skin.aspect);
    final w = h * skin.aspect;
    final left = (size.width - w) / 2;
    final stance = rig.stance;
    var i = 0;
    for (final pin in skin.pins) {
      skin.positions[i++] = left + pin.x * w + stance.dx(pin) * h;
      skin.positions[i++] = size.height - h + (pin.y + stance.dy(pin)) * h;
    }
    Offset point(double x, double y) {
      final pin = _Pin(x, y);
      return Offset(left + x * w + stance.dx(pin) * h, size.height - h + (y + stance.dy(pin)) * h);
    }

    final bow = _Bow.bows[rig.sprite];
    if (bow != null && stance.pull > 0) {
      final hand = point(bow.hand.dx, bow.hand.dy);
      final grip = point(bow.shelf.dx, bow.shelf.dy);
      final delta = (Offset(grip.dx - h * _Bow.drawLength, grip.dy) - hand) * stance.pull;
      for (final (index, weight) in skin.drawHand) {
        skin.positions[index * 2] += delta.dx * weight;
        skin.positions[index * 2 + 1] += delta.dy * weight;
      }
    }
    Offset? spearTip;
    final pole = skin.haft;
    if (pole != null) {
      final joint = point(pole.x, pole.y);
      final turn = (pole.reverse ? -1 : 1) * stance.turn + (pole.angle(skin.aspect) + rig.art.pitch) * stance.strike;
      final c = cos(turn), s = sin(turn);
      if (rig.style == FightingStyle.spear && stance.strike > 0) {
        final dx = (pole.tipX - pole.x) * w, dy = (pole.tipY - pole.y) * h;
        spearTip = joint + Offset(dx * c - dy * s, dx * s + dy * c);
      }
      final close = _smooth(turn.abs() / .34);
      for (final (index, dx) in skin.seams) {
        skin.positions[index * 2] += dx * w * close;
      }
      for (final index in skin.rigid) {
        final p = skin.pins[index];
        final x = (p.x - pole.x) * w, y = (p.y - pole.y) * h;
        skin.positions[index * 2] = joint.dx + x * c - y * s;
        skin.positions[index * 2 + 1] = joint.dy + x * s + y * c;
      }
    }
    final mesh = ui.Vertices.raw(
      ui.VertexMode.triangles,
      skin.positions,
      textureCoordinates: skin.uv,
      indices: skin.triangles,
    );
    canvas.drawVertices(mesh, BlendMode.srcOver, Paint()..shader = skin.shader);
    mesh.dispose();
    if (spearTip != null) {
      final flash = Paint()
        ..color = rig.art.tint.withValues(alpha: stance.strike * .8)
        ..strokeWidth = .009 * h;
      final length = .09 * h * stance.strike;
      canvas.drawLine(spearTip - Offset(length, 0), spearTip + Offset(length, 0), flash);
      canvas.drawLine(spearTip - Offset(0, length * .55), spearTip + Offset(0, length * .55), flash);
    }
    if (bow != null) {
      bow.paint(canvas, rig, h, stance.pull, point);
    }
    final cut = skin.blade;
    if (cut == null) return;
    final joint = _Pin(cut.x, cut.y);
    final rect = Rect.fromLTRB(cut.edge, min(cut.y, cut.tip), 1, max(cut.y, cut.tip));
    final src = Rect.fromLTRB(
      rect.left * skin.image.width,
      rect.top * skin.image.height,
      skin.image.width.toDouble(),
      rect.bottom * skin.image.height,
    );
    final dst = Rect.fromLTWH((rect.left - cut.x) * w, (rect.top - cut.y) * h, rect.width * w, rect.height * h);
    canvas.save();
    canvas.translate(left + cut.x * w + stance.dx(joint) * h, size.height - h + (cut.y + stance.dy(joint)) * h);
    canvas.rotate(cut.tip < cut.y ? stance.cut : -stance.cut);
    canvas.drawImageRect(skin.image, src, dst.inflate(.45), Paint()..filterQuality = FilterQuality.medium);
    // A single reflection follows the edge as the wrist rolls at rest.
    if (rig.battle == null && rig.pose == HeroPose.idle) {
      final progress = (rig.cycle.value - .29) / .13;
      if (progress > 0 && progress < 1) {
        final point = Offset((cut.tipX - cut.x) * w, (cut.tip - cut.y) * h) * (.25 + .68 * progress);
        final light = sin(progress * pi);
        final radius = h * .044 * light;
        final shine = Paint()..color = Gilt.light.withValues(alpha: light * .22);
        canvas.drawCircle(point, radius, shine);
        shine
          ..color = Colors.white.withValues(alpha: light)
          ..strokeWidth = h * .006;
        canvas.drawLine(point - Offset(radius, 0), point + Offset(radius, 0), shine);
        canvas.drawLine(point - Offset(0, radius * .6), point + Offset(0, radius * .6), shine);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FigurePainter old) => old.skin != skin || old.rig != rig;
}
