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
  final double draw, drive, travel, contact, recovery, recoil;

  BattleFrame._(this.style, this.draw, this.drive, this.travel, this.contact, this.recovery, this.recoil);

  factory BattleFrame(FightingStyle style, double time, {bool hurt = false}) {
    if (hurt) {
      final kick = _smooth(time / .18) * (1 - _smooth((time - .18) / .82));
      return BattleFrame._(style, 0, 0, 0, 0, 0, kick);
    }
    final elapsed = time * Dur.swing.inMicroseconds - Dur.windup.inMicroseconds;
    final lift = _unit(elapsed / Dur.out.inMicroseconds);
    final travel = switch (style) {
      FightingStyle.dagger => 1 - pow(1 - lift, 3).toDouble(),
      FightingStyle.mace => lift * lift,
      _ => _smooth(lift),
    };
    final contact = _unit(elapsed / (Dur.out + Dur.hold).inMicroseconds);
    final recovery = _unit((elapsed - (Dur.out + Dur.hold).inMicroseconds) / Dur.returnStep.inMicroseconds);
    final draw = _smooth(1 + elapsed / Dur.windup.inMicroseconds) * (1 - _smooth(contact * 2));
    final release = style.ranged ? _smooth(contact * 2.5) : _smooth((contact - .16) / .84);
    final drive = release * (1 - _smooth(recovery));
    return BattleFrame._(style, draw, drive, travel, contact, recovery, 0);
  }

  Offset offset(double distance, double height) {
    if (recoil > 0) return Offset(-min(14.0, height * .13) * recoil, 0);
    if (style.ranged || recovery >= 1) return Offset.zero;
    final advance = travel * (1 - _smooth(recovery));
    final hop = sin(pi * travel) + .48 * sin(pi * recovery);
    return Offset(distance * advance - height * .045 * draw, -height * style.leap * hop);
  }
}

/// Positions live in the illustration's own coordinates, so portraits with a
/// narrow silhouette and wide, caped costumes use the same rig. The last rows
/// of the mesh have zero weight: neither boot skates during a breath.
class _Pin {
  final double x, y, torso, head, hand, hem, shaft;

  _Pin(this.x, this.y, {bool pole = false})
    : torso = 1 - _smooth((y - .36) / .55),
      head = 1 - _smooth((y - .11) / .18),
      hand = _smooth((x - .68) / .18) * (1 - _smooth((y - .42) / .40)),
      shaft = pole ? _smooth((x + .16 * y - .67) / .16) : 0,
      hem = (1 - _smooth(x / .27)) * _smooth(y / .28) * (1 - _smooth((y - .70) / .22));
}

/// A continuous cycle plus a short action layered over it. The cloth trails
/// the shoulders, the hand leads the swing and the head follows the chest.
class _Stance {
  final double lean, rise, nod, wrist, reach, sweep, flutter, brace, cut;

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
  });

  double dx(_Pin p) {
    final body =
        lean * p.torso * (.80 - p.y) +
        nod * p.head * (.23 - p.y) +
        p.hand * (reach + sweep * (.38 - p.y)) +
        flutter * p.hem;
    // A pole pivots around its foot. Blend only at the join to the hand.
    final pole = (lean * .8 + reach * .7 + sweep * .48) * (1 - p.y);
    return body + (pole - body) * p.shaft;
  }

  double dy(_Pin p) {
    final body =
        (rise + lean * (p.x - .5) * .55) * p.torso +
        nod * p.head * (p.x - .5) * .42 +
        p.hand * (wrist + sweep * (p.x - .78) * .55) -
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

  _Rig(this.cycle, this.battle, this.pose, this.style, this.height, this.sprite)
    : ticks = Listenable.merge([cycle, battle]);

  _Stance get stance {
    final phase = cycle.value * pi * 2;
    final breath = sin(phase * 2);
    final sway = sin(phase + .35);
    final cloth = sin(phase * 3 - 1.1) + .32 * sin(phase * 5);
    final reading = pose == HeroPose.read;
    final ready = battle != null;
    final cast = style == FightingStyle.staff || style == FightingStyle.book;
    final heavy = style == FightingStyle.mace;
    final action = ready ? BattleFrame(style, battle!.value, hurt: pose == HeroPose.hurt) : null;
    final back = action?.draw ?? (pose == HeroPose.windup ? 1.0 : 0.0);
    final hit = action?.drive ?? (pose == HeroPose.strike ? 1.0 : 0.0);
    final hurt = action?.recoil ?? (pose == HeroPose.hurt ? 1.0 : 0.0);
    final cheer = pose == HeroPose.cheer ? 1.0 : 0.0;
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
    return _Stance(
      lean: (ready ? .022 : 0) + .021 * sway - .11 * back + (style.ranged ? .068 : .14) * hit - .16 * hurt,
      rise: -.015 * breath + (heavy ? .068 : .04) * back + .025 * hit + .05 * hurt - .014 * cheer,
      nod: (reading ? .09 : .045) * gesture + .018 * sin(phase * 2 - .55) - .085 * hurt,
      wrist:
          -.009 * sin(phase * 2 - .8) -
          (cast ? .028 : .012) * gesture -
          .046 * back +
          (cast ? -.024 : -.012) * hit -
          .09 * cheer,
      reach: .007 * sway + (style == FightingStyle.spear ? .085 : .031) * hit - .017 * back,
      sweep: .026 * sin(phase * 2 - .5) - (cast ? .085 : .035) * gesture + swing * (hit - back * .52) - .12 * cheer,
      flutter: .028 * cloth - .038 * hit + .026 * hurt,
      brace: hurt + back * .35,
      cut: .024 * sin(phase * 2 - .76) + .27 * flourish + 1.37 * hit - .12 * back + .16 * hurt,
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
  final ui.ImageShader shader;
  final List<_Pin> pins = [];
  late final Float32List positions, uv;
  late final Uint16List triangles;
  double get aspect => image.width / image.height;

  _Skin(this.image, _Rig rig)
    : blade = _Blade.cuts[rig.sprite],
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
    final xs = {for (int i = 0; i <= columns; i++) i / columns, if (cut != null) cut.edge}.toList()..sort();
    final ys = {
      for (int i = 0; i <= rows; i++) i / rows,
      if (cut != null) ...[cut.y, cut.tip],
    }.toList()..sort();
    final indices = <int>[];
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
    final mesh = ui.Vertices.raw(
      ui.VertexMode.triangles,
      skin.positions,
      textureCoordinates: skin.uv,
      indices: skin.triangles,
    );
    canvas.drawVertices(mesh, BlendMode.srcOver, Paint()..shader = skin.shader);
    mesh.dispose();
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
