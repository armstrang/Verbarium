// Small effects drawn by code, never image files: dust where a leap lands, sparks where a blow lands, a number that
// counts up to its new value, and candlelight wavering over the night page. Every one is gone with calm motion.
import 'dart:math';

import 'package:flutter/material.dart';

import 'pixel.dart';
import 'theme.dart';

/// Trails are drawn in hero-height units. Only this transparent layer updates
/// during a swing; the backdrop and the question stay out of the repaint.
class WeaponTrail extends CustomPainter {
  final Animation<double> clock;
  final FightingStyle style;
  final CombatArt art;
  final String sprite;
  final Offset origin, target;
  final double scale;
  final bool hurt, rising;

  WeaponTrail(
    this.clock,
    this.style, {
    required this.art,
    required this.sprite,
    required this.origin,
    required this.target,
    required this.scale,
    required this.hurt,
    required this.rising,
  }) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    if (scale <= 0 || t <= 0 || t >= 1) return;
    final frame = BattleFrame(style, t, hurt: hurt, art: art);
    final color = hurt ? const Color(0xffff8060) : art.tint;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    final end = (target - origin) / scale;
    if (hurt) {
      canvas.translate(-.06, .1);
      canvas.scale(-1, 1);
      _slash(canvas, color, min(1, t * 5), frame.recoil);
    } else if (style.ranged) {
      if (style == FightingStyle.bow) {
        if (art == CombatArt.truthsayer && frame.recovery > 0) {
          canvas.translate(end.dx, end.dy);
          _ring(canvas, color, .39 * frame.recovery, max(0, 1 - frame.recovery * 2.7));
        }
      } else {
        final cast = SpellCast(sprite, frame);
        final start = cast.origin * 1.125;
        canvas.translate(start.dx, start.dy);
        _projectile(canvas, end - start, color, frame, cast);
      }
    } else {
      final sweep = frame.drive;
      final fade = max(0.0, 1 - frame.recovery * 1.8);
      canvas.translate(end.dx, end.dy);
      canvas.rotate(art.pitch);
      switch (style) {
        case FightingStyle.spear:
          // The impact spreads from the point of contact.
          if (frame.recovery > 0) _ring(canvas, color, .31 * frame.recovery, fade);
        case FightingStyle.dagger:
          canvas.scale(.78);
          _slash(canvas, color, min(1, sweep * 1.6), fade);
          if (art.feints || art == CombatArt.scout) {
            canvas.scale(1, -1);
            _slash(canvas, color, max(0, sweep * 1.6 - .6), fade);
          }
        default:
          if (rising || art == CombatArt.monk) canvas.scale(1, -1);
          _slash(canvas, color, sweep, fade * .66);
          if (style == FightingStyle.mace && frame.recovery > 0) {
            _ring(canvas, color, frame.recovery * .52, fade);
          }
      }
    }
    canvas.restore();
  }

  void _slash(Canvas canvas, Color color, double progress, double opacity) {
    if (progress <= 0 || opacity <= 0) return;
    canvas.save();
    canvas.translate(-.23, 0);
    canvas.rotate(-1.25 + progress * 1.98);
    final paint = Paint();
    // Concentric, tapering edges around a narrow hot core.
    for (final width in [.09, .045, .017]) {
      final blade = Path()
        ..moveTo(.39, .08)
        ..quadraticBezierTo(.44, -.38, -.23, -.46)
        ..quadraticBezierTo(.44 - width * 2, -.32, .39, .08);
      paint.color = width < .02
          ? Colors.white.withValues(alpha: opacity)
          : color.withValues(alpha: opacity * (width > .05 ? .44 : .94));
      canvas.drawPath(blade, paint);
    }
    canvas.restore();
  }

  void _ring(Canvas canvas, Color color, double radius, double opacity) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .012
      ..color = color.withValues(alpha: opacity);
    canvas.drawCircle(Offset.zero, radius, paint);
  }

  Offset _spellPath(Offset end, double time) {
    // Each spell leaves the hand at zero and meets the hit cue at one.
    final t = switch (art) {
      CombatArt.chronomancer => time + sin(time * 2 * pi) * .15,
      CombatArt.archmage || CombatArt.runekeeper => time * time,
      CombatArt.battlemage || CombatArt.lexicon => 1 - (1 - time) * (1 - time),
      _ => time,
    };
    final wave = sin(pi * t);
    final rise = switch (art) {
      CombatArt.mystic || CombatArt.enchanter => .17 * sin(t * 3 * pi),
      CombatArt.archmage => .24 * wave,
      CombatArt.archivist => .18 * sin(t * 2 * pi),
      CombatArt.scribe => .09 * sin(t * 4 * pi) * wave,
      _ => art.pitch * wave,
    };
    return end * t - Offset(0, rise);
  }

  void _projectile(Canvas canvas, Offset end, Color color, BattleFrame frame, SpellCast cast) {
    final flight = cast.flight;
    final fade = max(0.0, 1 - frame.recovery * 2.7);
    if (fade == 0) return;
    if (art == CombatArt.oracle) {
      canvas.save();
      canvas.translate(end.dx, end.dy);
      _ring(canvas, color, .16 * (1 - flight), fade * frame.draw);
      canvas.restore();
    }
    final tip = _spellPath(end, flight);
    final charge = frame.contact == 0 ? max(0.0, (frame.draw - .35) / .65) : 1.0;
    if (charge == 0) return;
    final spark = min(1.0, flight / .24);
    final halo = (.095 + .035 * spark) * charge;
    if (halo > 0) {
      canvas.drawCircle(
        tip,
        halo,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: .82 * fade),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: tip, radius: halo)),
      );
    }
    if (style == FightingStyle.book) {
      canvas.save();
      // Unfold the seal beyond the page edge so the reader's face stays clear.
      final seal = art == CombatArt.runekeeper ? end : (cast.focus - cast.origin) * 1.125 + Offset(.089 * charge, 0);
      canvas.translate(seal.dx, seal.dy);
      canvas.rotate(clock.value * pi);
      final radius = .12 * charge;
      _ring(canvas, color, radius, fade * .72);
      final paint = Paint()
        ..color = color.withValues(alpha: fade * .83)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .005;
      for (var i = 0; i < 12; i++) {
        canvas.rotate(pi / 6);
        canvas.drawLine(Offset(radius * .88, 0), Offset(radius * (i.isEven ? 1.18 : 1.04), 0), paint);
      }
      final seals = switch (art) {
        CombatArt.scribe || CombatArt.lexicon => 1,
        CombatArt.polymath => 4,
        CombatArt.enchanter || CombatArt.archivist => 3,
        _ => 2,
      };
      for (int i = 0; i < seals; i++) {
        canvas.rotate(pi / (2 * seals));
        canvas.drawRect(Rect.fromCircle(center: Offset.zero, radius: radius * .63), paint);
      }
      canvas.restore();
    }
    if (style == FightingStyle.staff) {
      canvas.save();
      canvas.translate(tip.dx, tip.dy);
      canvas.rotate((art.pivot + flight) * 2 * pi);
      final motes = switch (art) {
        CombatArt.chronomancer => 12,
        CombatArt.bishop || CombatArt.battlemage => 4,
        CombatArt.archmage || CombatArt.wizard => 8,
        CombatArt.alchemist || CombatArt.mage => 3,
        _ => 6,
      };
      final light = Paint()..color = color.withValues(alpha: fade);
      for (var i = 0; i < motes; i++) {
        canvas.rotate(2 * pi / motes);
        canvas.drawCircle(Offset(.091 * charge, 0), .009 * charge, light);
      }
      canvas.restore();
    }
    final paint = Paint()..strokeCap = StrokeCap.round;
    // A tapered trail ends at the release point, never in front of the hand.
    for (int i = 12; i > 0; i--) {
      final p = flight - i * .021;
      if (p + .021 <= 0) continue;
      final weight = 1 - (i - 1) / 12;
      paint
        ..color = color.withValues(alpha: fade * .75 * weight)
        ..strokeWidth = .055 * weight;
      canvas.drawLine(_spellPath(end, max(0, p)), _spellPath(end, p + .021), paint);
    }
    paint.color = Colors.white.withValues(alpha: fade);
    canvas.drawCircle(tip, (.019 + .014 * spark) * charge, paint);
  }

  @override
  bool shouldRepaint(WeaponTrail old) =>
      clock != old.clock ||
      sprite != old.sprite ||
      style != old.style ||
      art != old.art ||
      origin != old.origin ||
      target != old.target ||
      scale != old.scale ||
      hurt != old.hurt ||
      rising != old.rising;
}

/// Dust kicked up under a landing: a few square motes thrown sideways and up, fading as they settle.
/// [t] runs 0 → 1; [px] is the size of one pixel of the sprite, so the motes match its grain.
class DustPainter extends CustomPainter {
  final double t, px;
  final Color color;
  final int seed;
  const DustPainter(this.t, this.color, this.px, this.seed);

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final r = Random(seed);
    final paint = Paint()..color = color.withValues(alpha: (1 - t) * 0.9);
    final s = (px * 2).roundToDouble().clamp(2.0, 6.0);
    for (var i = 0; i < 5; i++) {
      final side = i.isEven ? -1 : 1;
      final reach = 6 + r.nextDouble() * 14;
      final x = size.width / 2 + side * reach * Curves.easeOut.transform(t);
      final y = size.height - 4 - (4 + r.nextDouble() * 6) * sin(pi * t);
      canvas.drawRect(Rect.fromLTWH(_snap(x, s), _snap(y, s), s, s), paint);
    }
  }

  @override
  bool shouldRepaint(DustPainter o) => o.t != t || o.color != color;
}

/// Sparks where a blow lands: square chips flying out from the centre and fading. A critical blow throws more.
class SparkPainter extends CustomPainter {
  final double t, px;
  final Color color;
  final int seed, count;
  const SparkPainter(this.t, this.color, this.px, this.seed, this.count);

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final r = Random(seed * 7919);
    final c = size.center(Offset.zero);
    final s = (px * 2).roundToDouble().clamp(2.0, 6.0);
    final paint = Paint()..color = color.withValues(alpha: (1 - t * t).clamp(0.0, 1.0));
    final go = Curves.easeOut.transform(t);
    for (var i = 0; i < count; i++) {
      // thrown back towards the hero's side, in a fan
      final a = pi * (0.55 + 0.9 * (i + r.nextDouble() * 0.6) / count);
      final d = (10 + r.nextDouble() * 16) * go;
      final p = c + Offset(-cos(a).abs() * d * (i.isEven ? 1 : 0.6), -sin(a) * d * 0.8 + (i.isOdd ? d * 0.5 : 0));
      canvas.drawRect(Rect.fromLTWH(_snap(p.dx, s), _snap(p.dy, s), s, s), paint);
    }
  }

  @override
  bool shouldRepaint(SparkPainter o) => o.t != t || o.color != color;
}

double _snap(double v, double s) => (v / s).roundToDouble() * s;

/// A number that counts up (or down) to [value] from the one it showed before, like the wheels of a counter.
/// With calm motion it simply shows the new number. Screen readers hear only the final value.
class Odometer extends StatefulWidget {
  final int value;
  final TextStyle style;
  final String Function(int)? format;

  /// where the count starts the first time it is shown (none: it shows [value] at once)
  final int? from;
  const Odometer(this.value, {super.key, required this.style, this.format, this.from});

  @override
  State<Odometer> createState() => _OdometerState();
}

class _OdometerState extends State<Odometer> {
  late int _from = widget.from ?? widget.value;

  @override
  void didUpdateWidget(Odometer old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _from = old.value;
  }

  @override
  Widget build(BuildContext context) {
    final calm = Look.of(context).calm;
    final text = widget.format ?? (n) => '$n';
    final style = widget.style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Semantics(
      label: text(widget.value),
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          key: ValueKey(widget.value),
          tween: Tween(begin: calm ? 1 : 0, end: 1),
          duration: Dur.of(Dur.count, calm),
          curve: Ease.enter,
          builder: (context, t, _) => Text(text((_from + (widget.value - _from) * t).round()), style: style),
        ),
      ),
    );
  }
}

/// Candlelight over the night page: a warm glow from above, breathing by a few per cent. Night only, never with
/// calm motion, and drawn under the text so no contrast changes.
class CandleLight extends StatefulWidget {
  const CandleLight({super.key});

  @override
  State<CandleLight> createState() => _CandleLightState();
}

class _CandleLightState extends State<CandleLight> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Dur.candle);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final look = Look.of(context);
    if (look.calm || look.pal != Pal.night) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    if (look.pal != Pal.night) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final v = look.calm ? 0.0 : sin(_c.value * 2 * pi) * 0.5 + sin(_c.value * 6 * pi) * 0.2;
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -1.1),
                  radius: 1.25 + 0.03 * v,
                  colors: [
                    const Color(0xFFFFC46B).withValues(alpha: 0.075 + 0.02 * v),
                    const Color(0x00FFC46B),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
