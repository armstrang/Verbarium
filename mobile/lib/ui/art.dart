import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart';

/// The illustrations are packaged individually so a visit to the atlas never
/// decodes the whole cast. Small portraits use a separate thumbnail cache.
class Art extends StatelessWidget {
  final String name;
  final double? size;
  final BoxFit fit;
  final Alignment alignment;
  final bool thumbnail;
  final Color? tint;
  final ImageErrorWidgetBuilder? errorBuilder;

  const Art(
    this.name, {
    super.key,
    this.size,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.thumbnail = false,
    this.tint,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/illustrated/$name.webp',
    width: size,
    height: size,
    excludeFromSemantics: true,
    filterQuality: FilterQuality.medium,
    alignment: alignment,
    fit: fit,
    cacheHeight: thumbnail ? 132 : null,
    color: tint,
    colorBlendMode: BlendMode.srcIn,
    errorBuilder: errorBuilder,
  );
}

class Gilt {
  static const evergreen = Color(0xff15382f);
  static const amber = Color(0xffebc579);
  static const paper = Color(0xfffff4d9);
  static const rule = Color(0xffa37839);
  static const jade = Color(0xff20705a);
}

/// A bounded, static painting under moving foreground layers.
class Vista extends StatelessWidget {
  final String day, night;
  final Alignment alignment;
  final bool parallax;
  const Vista(this.day, {super.key, required this.night, this.alignment = Alignment.center, this.parallax = false});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final painting = RepaintBoundary(
      child: Art(look.pal.dark ? night : day, fit: BoxFit.cover, alignment: alignment),
    );
    final scroll = parallax && !look.calm ? Scrollable.maybeOf(context)?.position : null;
    if (scroll == null) return painting;
    return ClipRect(
      child: AnimatedBuilder(
        animation: scroll,
        child: painting,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, scroll.hasPixels ? scroll.pixels.clamp(0.0, 240.0) * .13 : 0),
          child: child,
        ),
      ),
    );
  }
}

class Folio extends StatelessWidget {
  final double height;
  const Folio({super.key, this.height = 110});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Art('study', fit: BoxFit.cover, alignment: Alignment(0, .34)),
            if (Look.of(context).pal.dark) const ColoredBox(color: Color(0x330d1821)),
            const Embers(),
          ],
        ),
      ),
    ),
  );
}

/// Only the particle layer repaints. No ticker survives calm mode.
class Embers extends StatelessWidget {
  const Embers({super.key});
  @override
  Widget build(BuildContext context) {
    if (Look.of(context).calm) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          duration: Dur.candle,
          tween: Tween(begin: 0, end: 1),
          builder: (_, value, _) => CustomPaint(painter: _Embers(value), size: Size.infinite),
        ),
      ),
    );
  }
}

class _Embers extends CustomPainter {
  final double time;
  const _Embers(this.time);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var i = 0; i < 14; i++) {
      final t = (time * 2 + i * .38196) % 1;
      final at = Offset(
        size.width * ((i * .716 + .03) % 1) + sin(t * pi * 2) * 8,
        size.height * ((i * .311 + .27) % 1) + 16 - t * 46,
      );
      final light = sin(pi * t) * sin(pi * time);
      canvas.drawCircle(at, 3.7, paint..color = Gilt.amber.withValues(alpha: .15 * light));
      canvas.drawCircle(at, i.isEven ? 1.55 : 1, paint..color = Gilt.paper.withValues(alpha: .9 * light));
    }
  }

  @override
  bool shouldRepaint(_Embers old) => old.time != time;
}

class SunDial extends StatelessWidget {
  final double diameter;
  const SunDial(this.diameter, {super.key});
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: TweenAnimationBuilder<double>(
      duration: Dur.of(Dur.draw, Look.of(context).calm),
      tween: Tween(begin: -.32, end: 0),
      curve: Ease.enter,
      child: RepaintBoundary(
        child: CustomPaint(size: Size.square(diameter), painter: const _SunDial()),
      ),
      builder: (_, angle, child) => Transform.rotate(angle: angle, child: child),
    ),
  );
}

class _SunDial extends CustomPainter {
  const _SunDial();
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..shader = const RadialGradient(colors: [Color(0x88ffe895), Color(0x18ffc449), Color(0x00ffc449)])
          .createShader(Offset.zero & size);
    canvas.drawCircle(center, r, paint);
    paint
      ..shader = null
      ..style = PaintingStyle.stroke
      ..color = const Color(0x99ffe49c);
    canvas.drawCircle(center, r * .91, paint);
    canvas.drawCircle(center, r * .96, paint);
    for (var i = 0; i < 80; i++) {
      final vector = Offset.fromDirection(2 * pi * i / 80, r);
      canvas.drawLine(
        center + vector * (i % 5 == 0 ? 0.88 : .93),
        center + vector,
        paint..strokeWidth = i % 5 == 0 ? 1.7 : .85,
      );
    }
  }

  @override
  bool shouldRepaint(_SunDial old) => false;
}

class JewelRule extends StatelessWidget {
  const JewelRule({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 4,
    child: Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Gilt.rule, Color(0xffffe295), Gilt.rule],
              ),
            ),
          ),
        ),
        Positioned(
          child: OverflowBox(
            maxWidth: 16,
            maxHeight: 16,
            child: Transform.rotate(
              angle: pi / 4,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: Gilt.jade,
                  border: Border.all(color: Gilt.amber, width: 2),
                  boxShadow: const [BoxShadow(color: Gilt.rule, spreadRadius: 1)],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Each job has an individual bust for close views and an independent
/// full-body illustration for movement on the field.
class Portrait extends StatelessWidget {
  final String job;
  final double? size;
  final Avatar? preview;
  const Portrait(this.job, {super.key, this.size, this.preview});
  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final avatar = preview ?? look.avatar;
    final asset = avatar.portrait(job);
    return TweenAnimationBuilder<double>(
      key: ValueKey(asset),
      duration: Dur.of(Dur.settle, look.calm),
      curve: Ease.enter,
      tween: Tween(begin: .94, end: 1),
      child: RepaintBoundary(
        child: Art(
          asset,
          size: size,
          thumbnail: size != null && size! < 64,
          alignment: Alignment.bottomCenter,
          errorBuilder: (_, _, _) => Art(avatar.sprite(job), size: size),
        ),
      ),
      builder: (_, v, child) => Transform.scale(scale: v, alignment: Alignment.bottomCenter, child: child),
    );
  }
}

/// A brief stream of gold from the opened chest to the visible XP meter.
class RewardFlight extends CustomPainter {
  final Offset start, end;
  final double time;
  const RewardFlight(this.start, this.end, this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var i = 0; i < 10; i++) {
      final t = ((time - i * .023) / .79).clamp(0.0, 1.0);
      if (t == 0 || t == 1) continue;
      final arc = sin(t * pi);
      final at =
          Offset.lerp(start, end, Curves.easeInOut.transform(t))! +
          Offset(arc * (size.width * .31 + 14 * sin(i * 3.5)), -32 * arc);
      canvas.drawCircle(at, 9 * arc, paint..color = const Color(0x4de6a336));
      canvas.drawCircle(at, 4 * arc, paint..color = Gilt.rule);
      canvas.drawCircle(at, 3 * arc, paint..color = Gilt.amber);
      canvas.drawCircle(at, 1.6 * arc, paint..color = Gilt.paper);
    }
  }

  @override
  bool shouldRepaint(RewardFlight old) => time != old.time || start != old.start || end != old.end;
}
