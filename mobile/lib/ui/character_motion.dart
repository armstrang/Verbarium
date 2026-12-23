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

  bool get lunges => this == sword || this == spear || this == dagger;

  // Space above the helmet for the blade in high guard, in body heights.
  double get headroom => switch (this) {
    sword => .125,
    mace => .15,
    _ => 0,
  };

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
    // The lead foot starts to unload just before the arm leaves guard.
    final start = style.ranged
        ? 0.0
        : style == FightingStyle.mace
        ? .12
        : .19;
    final lift = _unit((elapsed / Dur.out.inMicroseconds + start) / (1 + start));
    // Time the stride separately from the weapon. Bias a quick step
    // forward and a heavy step back without skipping the support phase.
    final bias = style == FightingStyle.mace ? -.35 : 0.0;
    final pace = bias + .5 - (art?.pivot ?? .5);
    // Translate the centre of mass once, from push-off to extension.
    // The lead heel settles earlier (see Footwork), before the arm finishes.
    final phase = elapsed / (Dur.out + Dur.hold).inMicroseconds;
    final travel = style.lunges
        ? _smooth((phase + .20) / (style == FightingStyle.dagger ? 1.02 : 1.14))
        : _smooth(lift + pace * lift * (1 - lift));
    final contact = _unit(phase);
    final recovery = _unit((elapsed - (Dur.out + Dur.hold).inMicroseconds) / Dur.returnStep.inMicroseconds);
    final wind = _unit(1 + elapsed / Dur.windup.inMicroseconds);
    final anticipation = switch (style) {
      FightingStyle.bow => _smooth(wind / (art == CombatArt.marksman ? .68 : .95)),
      FightingStyle.mace => _smooth(wind * (.62 + .38 * wind)),
      FightingStyle.dagger => _smooth(wind / .92),
      _ => _smooth(wind),
    };
    final delay = art?.delay ?? .16;
    // The arms start to unfold before the edge turns. A delayed heavy
    // strike still needs time to accelerate over a useful arc.
    final leadIn = delay * .46;
    final through = _unit((contact - leadIn) / (1 - leadIn));
    final release = switch (style) {
      FightingStyle.bow => _smooth(contact / arrowRelease),
      FightingStyle.staff || FightingStyle.book => _castDrive(contact, delay),
      FightingStyle.mace => _smooth(through * (.83 + .17 * through)),
      FightingStyle.dagger => _smooth(through / .95),
      _ => _smooth(through),
    };
    final draw = anticipation * (1 - release);
    final withdraw = switch (style) {
      FightingStyle.dagger => _smooth((recovery - .10) / .72),
      FightingStyle.spear => _smooth((recovery - .10) / .77),
      FightingStyle.bow => _smooth((recovery - .26) / .74),
      _ => _retreat(recovery),
    };
    final drive = release * (1 - withdraw);
    return BattleFrame._(style, art, draw, drive, travel, contact, recovery, 0);
  }

  static double _castDrive(double contact, double delay) => _smooth(contact / (.38 + delay));
  static const arrowRelease = .24;
  // Keep the contact silhouette for a few frames before releasing the weight.
  static double _retreat(double recovery) => _smooth((recovery - .135) / .865);
  double get retreat => style.lunges ? _smooth((recovery - .10) / .90) : _retreat(recovery);
  // Initiate with the hips, then the chest and finally the weapon.
  double get transfer {
    if (style.ranged || contact == 0) return drive;
    final start = (art?.delay ?? .16) * .18;
    final plant = _smooth((contact - start) / (.81 - start));
    return plant * (1 - _smooth((recovery - .19) / .81));
  }

  double get load {
    if (style.ranged) return draw;
    if (contact == 0) return 1 - (1 - draw) * (1 - draw);
    return (1 - transfer) * (1 - _smooth(contact / .96));
  }

  double get stringPull => contact > 0 ? draw : _smooth((draw - .31) / .69);
  double get arrowFlight => _unit((contact - arrowRelease) / (1 - arrowRelease));

  bool get airborne => !style.lunges && !style.ranged && (art?.leaps ?? (style.leap >= .08));

  Offset offset(double distance, double height) {
    if (recoil > 0) return Offset(-min(14.0, height * .13) * recoil, 0);
    if (style.ranged || art?.planted == true || recovery >= 1) return Offset.zero;
    final advance = travel * (1 - retreat);
    // Land once. The fighter steps back under control instead of
    // bouncing off the floor for a second time.
    final hop = airborne ? 4 * travel * (1 - travel) : 0.0;
    return Offset(distance * advance, -height * (art?.hop ?? style.leap) * hop);
  }
}

/// Texture-space skinning weights. Cached once for the decoded costume.
class _Pin {
  final double x, y, head, hem, shaft, front, leg, knee, ankle, lumbar;
  final Offset rest;
  final double sleeve;
  _Pin(this.x, this.y, double aspect, _Focus? staff)
    : rest = Offset((x - .5) * aspect, y),
      lumbar = _smooth((y - .34) / .12),
      head = 1 - _smooth((y - .165) / .095),
      shaft = staff?.weight(x, y) ?? 0,
      sleeve = staff == null
          ? 0
          : 1 - _smooth((Offset((x - staff.x) * aspect + .075, y - staff.y - .048)).distance / .117),
      front = _smooth((x - .42) / .18),
      leg = _smooth((y - .47) / .145),
      knee = _smooth((y - .66) / .15),
      ankle = _smooth((y - .835) / .083),
      hem = (1 - _smooth(x / .25)) * _smooth(y / .28) * (1 - _smooth((y - .65) / .22));
}

/// A continuous cycle plus a short action layered over it. The cloth trails
/// the shoulders, the hand leads the swing and the head follows the chest.
class _Stance {
  final double lean, rise, nod, wrist, reach, sweep, flutter, brace, cut, turn, pull, idleTurn;
  final bool farHand;
  final double hip, aim, release, twist;
  final Footwork steps;
  final SpellCast? cast;
  final BattleFrame? melee;
  final _Lunge? lunge;
  Offset get pelvis => steps.support(Offset(hip, rise));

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
    required this.idleTurn,
    required this.pull,
    required this.farHand,
    required this.aim,
    required this.release,
    required this.hip,
    required this.twist,
    required this.steps,
    required this.cast,
    required this.melee,
    required this.lunge,
  });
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
  final double stride;

  _Rig(
    this.cycle,
    this.battle,
    this.pose,
    this.style,
    this.height,
    this.sprite,
    this.art,
    this.taunt,
    this.bowTarget,
    this.stride,
  ) : ticks = Listenable.merge([cycle, battle, taunt]);

  _Stance get stance => stanceAt(battle?.value);

  _Stance stanceAt(double? time) {
    final phase = cycle.value * pi * 2;
    final breath = sin(phase * 2);
    final sway = sin(phase + .35);
    final cloth = sin(phase * 3 - 1.1) + .32 * sin(phase * 5);
    final reading = pose == HeroPose.read;
    final active = pose == HeroPose.strike || pose == HeroPose.windup || pose == HeroPose.hurt;
    final action = time != null && active ? BattleFrame(style, time, hurt: pose == HeroPose.hurt, art: art) : null;
    // Fade an interrupted gesture into anticipation. In the gallery the same
    // signature gesture plays at low amplitude once per breathing cycle.
    final gallery = battle == null && pose == HeroPose.idle;
    final t = gallery ? _unit((cycle.value - .27) / .57) : taunt.value;
    final strength = gallery
        ? .22
        : action == null
        ? 1.0
        : 1 - _smooth(time! / .18);
    final (opening, reply) = art.challenge(t);
    final a = opening * strength, b = reply * strength;
    final accent = art.accent(t) * strength;
    final first = art._opening, second = art._reply;
    final (load, land) = art.beats;
    final back = action?.draw ?? (pose == HeroPose.windup ? 1.0 : 0.0);
    final hit = action?.drive ?? (pose == HeroPose.strike ? 1.0 : 0.0);
    final transfer = action?.transfer ?? hit;
    final torsoDrive = .62 * transfer + .38 * hit;
    // The pelvis starts the turn. The shoulder catches up, then the wrist
    // overtakes it. These differences vanish at rest and on the contact cue.
    final lead = transfer - hit;
    final weighted = action?.load ?? back;
    final hurt = action?.recoil ?? (pose == HeroPose.hurt ? 1.0 : 0.0);
    final cheer = battle == null && pose == HeroPose.cheer ? 1.0 : 0.0;
    final gesture = pow((1 + sin(phase - .8)) / 2, 5).toDouble();
    final steady = 1 - _unit(back + hit);
    final flourish = battle != null || reading ? 0.0 : gesture;
    final bow = style == FightingStyle.bow;
    final heavy = style == FightingStyle.mace;
    final spear = style == FightingStyle.spear;
    final casting =
        action != null && pose != HeroPose.hurt && (style == FightingStyle.book || style == FightingStyle.staff);
    final cast = casting ? SpellCast(sprite, action) : null;
    final farHand = _Haft.grips[sprite]?.farHand ?? false;
    final feint = art.feints && (action == null || action.contact == 0) ? sin(back * pi) * back : 0.0;
    final contact = action?.contact ?? hit;
    final recovery = action?.recovery ?? 0.0;
    final melee = style.ranged || pose == HeroPose.hurt ? null : action;
    // A planted boot compresses the knee before the upper body settles.
    final plant = melee == null || art.planted ? 0.0 : sin(pi * _smooth((contact - .58) / .42));
    final settle = melee == null ? 0.0 : sin(pi * _smooth((recovery - .66) / .34));
    final follow = melee == null
        ? sin(pi * _smooth((recovery - .12) / .55))
        : sin(pi * _smooth(recovery / (heavy ? .61 : .44)));
    final arc = style.ranged || spear || art.thrust ? 0.0 : 4 * back * hit;
    final recoil = sin(pi * _smooth((contact - BattleFrame.arrowRelease) / .54));
    final aim = bow
        ? (first == _Cue.aim
              ? a
              : second == _Cue.aim
              ? b
              : 0.0)
        : 0.0;
    final aimHold = bow && !gallery ? _unit(back + hit + aim * .64) : 0.0;

    final roll = first.turn * a + second.turn * b + accent * .18;
    final scanning = first == _Cue.search
        ? a
        : second == _Cue.search
        ? b
        : 0.0;
    final lean =
        first.lean * a +
        second.lean * b +
        load.lean * weighted +
        land.lean * torsoDrive +
        .018 * sway * steady -
        .19 * hurt +
        feint * .19 +
        (heavy ? .074 : .022) * follow;
    final shieldTap = first == _Cue.guard
        ? a * sin(t * 9 * pi)
        : second == _Cue.guard
        ? b * sin(t * 6 * pi)
        : 0.0;
    final brace = first.block * a + second.block * b + hurt + load.guard * back + land.guard * hit + .19 * shieldTap;
    final lift = (first.lift * a + second.lift * b) * .53 + accent * .025;
    final sink = first.dip * a + second.dip * b + land.sink * transfer + load.sink * weighted;
    final ready = battle != null ? .016 * steady : 0.0;
    // The low grip must clear the hip before the mace head swings through.
    final berserker = art == CombatArt.berserker;
    final lowSwing = berserker && farHand;
    final extension = art.gripExtension(farHand);
    final handDrive = hit + (berserker ? .45 : .24) * lead;
    final lowBlade = _Haft.grips[sprite]?.reverse ?? _Blade.cuts[sprite]?.reverse ?? false;
    final raised = melee != null && lowBlade;
    final pullBack = raised
        ? load.lift.clamp(.043, .066)
        : melee == null
        ? load.lift
        : load.lift.clamp(-.05, .068);
    final reach =
        (lowSwing ? -.07 : load.reach) * max(0.0, back - .24 * lead) +
        land.reach * handDrive +
        extension.dx * (lowSwing ? handDrive : hit) +
        .006 * sway * steady +
        .055 * roll +
        feint * .079 +
        aim * .065;
    final sweep =
        (lowSwing ? -.38 : load.roll) * back +
        land.roll * hit +
        (art.reverses
                ? -.16
                : berserker
                ? .12
                : heavy
                ? .38
                : .18) *
            follow;
    final pointing = spear || art.thrust;
    final turn = roll + .022 * sway * steady + .15 * flourish + (pointing ? load.roll * back : sweep) + .39 * feint;
    final lunge = melee != null && style.lunges ? _Lunge(melee, lowBlade, farHand) : null;
    final balance = lunge?.balance ?? 0;
    // A planted cut already bends the front knee through weight transfer.
    // Keep the impact dip small so the grip does not bounce up mid-cut.
    final compression = lunge != null && !lunge.point
        ? .003
        : art.leaps
        ? .027
        : .012;
    return _Stance(
      lunge: lunge,
      melee: melee,
      cast: cast,
      lean: lean * .83 + ready + (lunge?.incline ?? 0),
      hip: lean * .115 + .018 * transfer + .017 * accent + .026 * lead - .015 * weighted - .024 * balance,
      twist: .095 * lead - .04 * weighted + .035 * follow - .023 * settle + (lunge?.coil ?? 0),
      steps: action == null
          ? Footwork._gesture(art, taunt.value, gallery ? 0 : accent)
          : Footwork.step(action, stride, height: height),
      rise:
          .43 * sink +
          (lunge?.sink ?? 0) +
          compression * plant +
          .008 * settle -
          .0075 * breath * steady +
          .037 * hurt +
          .012 * lead -
          .014 * cheer +
          (heavy ? .016 : .008) * follow -
          .014 * accent,
      nod:
          (first.nod * a + second.nod * b) * .68 +
          (lunge?.sight ?? 0) +
          .105 * scanning * sin(4 * pi * t) +
          (reading ? .09 : .044) * gesture +
          (casting ? (style == FightingStyle.book ? .11 : -.055) * back - .07 * hit : 0) +
          .016 * sin(phase * 2 - .55) -
          .085 * hurt -
          .07 * lead -
          .037 * plant -
          art.pitch * hit * .3 -
          .08 * accent,
      wrist: lunge != null
          ? -.007 * sin(phase * 2 - .8) - lift - .012 * gesture
          : -.007 * sin(phase * 2 - .8) * steady -
                lift -
                .012 * gesture * steady -
                pullBack * back -
                land.lift * hit -
                (raised
                        ? .008
                        : heavy
                        ? .069
                        : .036) *
                    arc +
                extension.dy * hit -
                .09 * cheer -
                .05 * aim +
                (raised
                        ? -.022
                        : heavy
                        ? .035
                        : .019) *
                    follow +
                (bow ? .018 * recoil : 0),
      reach: lunge != null ? .006 * sway + .055 * roll : reach - (bow ? .024 * recoil : 0),
      sweep: .024 * sin(phase * 2 - .5) - .035 * gesture + .4 * turn,
      flutter: .010 * cloth - .016 * hit + .016 * hurt - .016 * lean + .015 * follow + (lunge?.drag ?? 0),
      brace: brace,
      cut: turn + .13 * flourish + .16 * hurt,
      turn: turn,
      idleTurn: roll + .022 * sway * steady,
      pull: gallery ? 0 : max(action?.stringPull ?? 0.0, .65 * aim),
      aim: aimHold,
      release: bow ? recoil : 0,
      farHand: farHand,
    );
  }

  Widget accessory(Widget child, {required double x, required double y, bool guard = false}) {
    return AnimatedBuilder(
      animation: ticks,
      child: child,
      builder: (context, child) {
        final s = stance;
        final block = guard ? s.brace : 0.0;
        if (guard && battle != null && !style.ranged) {
          // The off hand counters the weapon. Solve the shield grip from
          // its shoulder so a large guard cannot pull the arm out of reach.
          final torso = _Skeleton.chest(_Skeleton.lowerBack(s.pelvis, s.lean, s.twist), s.lean);
          final root = torso.place(_Skeleton.socket(x < .5));
          final grip = Offset((x - .5) / 1.125, y);
          final counter = (s.melee?.drive ?? 0) * (1 - _unit(block));
          final wanted = torso.place(grip) + Offset(.105 * block - .045 * counter, -.122 * block - .022 * counter);
          final arm = JointChain(root, wanted, .151, .169);
          return Transform.translate(
            offset: (arm.end - grip) * height,
            child: Transform.rotate(angle: s.lean - .28 * block + .11 * counter, child: child),
          );
        }
        return Transform.translate(
          offset: (s.pelvis + Offset(s.lean * (.58 - y) + .108 * block, -.125 * block)) * height,
          child: Transform.rotate(angle: s.lean + s.sweep * x * .28 - .30 * block, child: child),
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
  final double x, y, tip, edge, tipX, aspect;
  final double? pommel;
  const _Blade(this.x, this.y, this.tip, this.edge, this.tipX, this.aspect, {this.pommel});
  bool get reverse => tip > y;
  double get top => reverse ? y : 0;
  double get bottom => pommel ?? max(y, tip);

  static const cuts = {
    'blade': _Blade(.779, .38, .004, .729, .987, 413 / 690, pommel: .445),
    'crusader': _Blade(.857, .381, .004, .799, .897, 293 / 496, pommel: .484),
    'blademaster': _Blade(.786, .406, .006, .744, .976, 300 / 493, pommel: .5),
    'spellblade': _Blade(.767, .405, .004, .725, .993, 307 / 491, pommel: .511),
    'justicar': _Blade(.843, .402, .006, .785, .95, 314 / 505, pommel: .582),
    'champion': _Blade(.822, .459, .004, .773, .957, 287 / 513, pommel: .56),
    'sovereign': _Blade(.809, .407, .006, .75, .904, 333 / 503, pommel: .542),
    'fogbreaker': _Blade(.804, .416, .006, .766, .919, 319 / 499, pommel: .581),
    'f-blade': _Blade(.902, .414, .94, .84, .86, 240 / 481),
    'f-duelist': _Blade(.902, .421, .965, .839, .84, 272 / 508),
  };
}

class _Skin {
  static const columns = 18, rows = 24;
  final ui.Image image;
  final _Blade? blade;
  final _Haft? haft;
  final _Bow? bow;
  final _Focus? staff;
  late final Offset grip =
      bow?.shelf ?? Offset(haft?.x ?? blade?.x ?? staff?.x ?? .80, haft?.y ?? blade?.y ?? staff?.y ?? .38);
  _Pin pin(double x, double y) => _Pin(x, y, aspect, staff);
  final List<int> rigid = [];

  final List<(int, _Pin)> seams = [];
  late final Uint16List weaponTriangles;
  final ui.ImageShader shader;
  final List<_Pin> pins = [];
  late final Float32List positions, uv;
  late final Uint16List triangles;
  double get aspect => image.width / image.height;

  _Skin(this.image, _Rig rig)
    : blade = _Blade.cuts[rig.sprite],
      haft = _Haft.grips[rig.sprite],
      bow = _Bow.bows[rig.sprite],
      staff = _Focus.grips[rig.sprite],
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
    final top = pole?.top ?? 0.0;
    final bottom = pole?.bottom ?? (bow == null ? 1.0 : min(.945, bow!.lower.dy + .012));
    final ys = {
      for (int i = 0; i <= rows; i++) i / rows,
      if (cut != null) ...[cut.top, cut.bottom],
      if (staff != null) ...[.185, .215, staff!.y, staff!.gemY],
      if (pole != null || bow != null) ...[grip.dy, top, bottom],
    }.toList()..sort();
    final indices = <int>[];
    final behindShield = <int>[];
    final underlay = <int, double>{};
    // Guardian's lance covers most of the forward greave in the source
    // painting. Bind a strip of the opposite greave underneath the shaft.
    if (rig.sprite == 'guardian') {
      for (final (y, x, sample) in [
        (.750, .686, .324),
        (.795, .676, .305),
        (.845, .658, .278),
        (.900, .643, .253),
        (.936, .632, .239),
      ]) {
        final i = pins.length;
        for (final side in [-1, 1]) {
          pins.add(pin(x + side * .041, y));
          underlay[pins.length - 1] = sample - side * .041;
        }
        if (i > 0) indices.addAll([i - 2, i - 1, i, i - 1, i + 1, i]);
      }
    }
    final weaponIndices = <int>[];
    if (pole != null || bow != null) {
      // Duplicate only the column boundaries so a rigid weapon can move
      // independently of the tunic on either side of it.
      for (final band in [0, 2, if (pole?.farHand == true || pole?.shield == true) 3, 1]) {
        final count = [14, 4, 4, 4][band];
        final rowsInBand = [
          for (final y in ys) ...[
            if (band == 1 && y == top && y > 0) (y, false),
            (y, y >= top && y <= bottom),
            if (band == 1 && y == bottom && y < 1) (y, false),
          ],
        ];
        for (final (y, inside) in rowsInBand) {
          final (left, right) = pole?.edges(y.clamp(top, bottom)) ?? bow!.edges(rig.sprite, y.clamp(top, bottom));
          final start = [0.0, left, right, left][band], end = [left, right, 1.0, right][band];
          for (int k = 0; k <= count; k++) {
            final i = pins.length;
            final x = start + (end - start) * k / count;
            pins.add(pin(x, y));
            if (inside && band == 1) rigid.add(i);
            if (band == 3) {
              // Another strip of the cloak sits behind the raised weapon.
              if (pole!.shield) {
                if (y < .29 || y > bottom) continue;
                underlay[i] = x - .16;
                if (y == bottom) continue;
              } else {
                final mace = rig.sprite == 'f-berserker';
                if (!inside || (mace && y > .71)) continue;
                underlay[i] = x + (mace ? .125 : .195);
                if (y == bottom || (mace && y >= .68)) continue;
              }
            }
            if (pole?.farHand != true &&
                inside &&
                (band == 0 && k == count || band == 2 && k == 0) &&
                right < 1 &&
                left > 0) {
              // Both sides of a vacated shaft meet at a shared skinned
              // position, even when the knee rotates away from the hip.
              final middle = (left + right) / 2;
              seams.add((i, pin(y >= grip.dy ? middle : x + (middle - x).clamp(-.034, .034), y)));
            }
            if (k == count || y == 1 || (band == 1 && (y == top && !inside || y == bottom && inside))) {
              continue;
            }
            final below = i + count + 1;
            // The far hand carries the spear behind the shield. Keep its
            // grip in front while the butt passes behind the body.
            var dest = indices;
            if (band == 1 && inside) {
              final tail = pole != null && pole.butt - pole.y > .35 && y >= grip.dy + .035;
              dest = tail ? behindShield : weaponIndices;
            }
            dest.addAll([i, i + 1, below, i + 1, below + 1, below]);
          }
        }
      }
    } else {
      final xs = {
        for (int i = 0; i <= columns; i++) i / columns,
        if (cut != null) cut.edge,
        if (staff != null) ...[.711, .792, staff!.x, staff!.gemX],
        if (staff?.crown case final edge?) ...[edge - .024, edge],
      }.toList()..sort();
      for (final y in ys) {
        for (final x in xs) {
          final i = pins.length;
          pins.add(pin(x, y));
          if (x == 1 || y == 1) continue;
          if (cut != null && x >= cut.edge && y >= cut.top && y < cut.bottom) continue;
          final below = i + xs.length;
          indices.addAll([i, i + 1, below, i + 1, below + 1, below]);
        }
      }
    }
    positions = Float32List(pins.length * 2);
    triangles = Uint16List.fromList([...behindShield, ...indices]);
    weaponTriangles = Uint16List.fromList(weaponIndices);
    uv = Float32List.fromList([
      for (final p in pins) ...[p.x * image.width, p.y * image.height],
    ]);
    for (final e in underlay.entries) {
      uv[e.key * 2] = e.value * image.width;
    }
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
    if (h <= 0) return;
    final stance = rig.stance;
    final bow = skin.bow;
    final pole = skin.haft;
    final cut = skin.blade;
    final bones = _Skeleton(stance, skin.aspect, skin.grip, bow, skin.staff);
    final center = Offset(size.width / 2, size.height - h);
    final joint = center + bones.hand * h;
    final held = pole != null || cut != null ? MeleePose._solve(bones, pole, cut) : null;
    final hasArm = held != null || bow != null;
    if (held != null && stance.melee != null) {
      _edgeTrail(canvas, rig, skin, held, center, h);
    }
    if (hasArm && !stance.farHand) _WeaponArm.paint(canvas, rig, skin.image, bones, h, center);
    var i = 0;
    for (final pin in skin.pins) {
      final position = center + bones.project(pin) * h;
      skin.positions[i++] = position.dx;
      skin.positions[i++] = position.dy;
    }
    if (pole != null || bow != null) {
      final turn = held?.turn ?? 0.0;
      final weapon = pole == null ? bones.weapon : _Bone(bones.local(skin.grip), bones.hand, turn);
      final close = _smooth((turn.abs() + stance.reach.abs() * 2) / .34);
      for (final (index, seam) in skin.seams) {
        final point = center + bones.project(seam) * h;
        skin.positions[index * 2] += (point.dx - skin.positions[index * 2]) * close;
        skin.positions[index * 2 + 1] += (point.dy - skin.positions[index * 2 + 1]) * close;
      }
      for (final index in skin.rigid) {
        final position = center + weapon.place(skin.pins[index].rest) * h;
        skin.positions[index * 2] = position.dx;
        skin.positions[index * 2 + 1] = position.dy;
      }
    }
    void layer(Uint16List triangles) {
      final mesh = ui.Vertices.raw(
        ui.VertexMode.triangles,
        skin.positions,
        textureCoordinates: skin.uv,
        indices: triangles,
      );
      canvas.drawVertices(mesh, BlendMode.srcOver, Paint()..shader = skin.shader);
      mesh.dispose();
    }

    final cuff = _WeaponArm.cuffs[rig.sprite];
    if ((bow != null || cuff != null) && bones.activity > 0) {
      canvas.save();
      if (bow != null) {
        bow.trimSleeve(canvas, bones, rig.sprite, center, h, size);
      } else {
        _WeaponArm.trimCuff(canvas, bones, center, h, cuff!);
      }
      layer(skin.triangles);
      canvas.restore();
    } else {
      layer(skin.triangles);
    }
    if (hasArm && stance.farHand) _WeaponArm.paint(canvas, rig, skin.image, bones, h, center);
    if (skin.weaponTriangles.isNotEmpty) layer(skin.weaponTriangles);
    if (hasArm) _WeaponArm.fist(canvas, skin.image, skin.grip, joint, h, held?.turn ?? 0);
    if (bow != null) bow.paint(canvas, rig, h, bones, center, skin.image);
    if (cut == null) return;
    final rect = Rect.fromLTRB(cut.edge, cut.top, 1, cut.bottom);
    final src = Rect.fromLTRB(
      rect.left * skin.image.width,
      rect.top * skin.image.height,
      skin.image.width.toDouble(),
      rect.bottom * skin.image.height,
    );
    final dst = Rect.fromLTWH((rect.left - cut.x) * w, (rect.top - cut.y) * h, rect.width * w, rect.height * h);
    canvas.save();
    canvas.translate(joint.dx, joint.dy);
    canvas.rotate(held!.turn);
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
