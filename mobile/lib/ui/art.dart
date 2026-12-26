import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  final ImageFrameBuilder? frameBuilder;

  const Art(
    this.name, {
    super.key,
    this.size,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.thumbnail = false,
    this.tint,
    this.errorBuilder,
    this.frameBuilder,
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
    frameBuilder: frameBuilder,
  );
}

class Gilt {
  static const pine = Color(0xff0a2522);
  static const light = Color(0xffffe6a5);
  static const bronze = Color(0xff805122);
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

/// A painted chapter heading. The foreground is separate from the gently
/// scrolling scene, so controls and their hit targets stay in place.
class StoryCover extends StatelessWidget {
  final String day, night;
  final Color jewel;
  final Widget child;
  final Alignment alignment;

  /// a shade between the scene and the words, over the whole cover (behind the status bar too)
  final Gradient? shade;
  const StoryCover({
    super.key,
    required this.day,
    required this.night,
    required this.child,
    this.jewel = Gilt.jade,
    this.alignment = Alignment.center,
    this.shade,
  });

  @override
  Widget build(BuildContext context) {
    // The scene runs up behind the status bar, whose icons are white for as long as the cover is under them; the
    // words and buttons begin below it. Where a safe area above has already kept the bar free, the inset is 0.
    final cover = Column(
      children: [
        ColoredBox(
          color: Gilt.pine,
          child: Stack(
            children: [
              Positioned.fill(
                child: Vista(day, night: night, parallax: true, alignment: alignment),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xed051815), Color(0x13031513), Color(0x09031513), Color(0xec061e1b)],
                      stops: [0, .34, .66, 1],
                    ),
                  ),
                ),
              ),
              if (shade != null)
                Positioned.fill(
                  child: DecoratedBox(decoration: BoxDecoration(gradient: shade)),
                ),
              Padding(
                padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
                child: child,
              ),
              const Positioned.fill(child: Embers()),
            ],
          ),
        ),
        JewelRule(jewel: jewel),
      ],
    );
    return _CoverMark(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: cover,
      ),
    );
  }
}

/// A page that opens with a [StoryCover] reaching the top edge of the screen. The cover scrolls behind the status
/// bar; whatever follows it stops below the bar, so no line of the page is ever read through the clock.
class CoverPage extends StatefulWidget {
  final Widget child;
  const CoverPage({super.key, required this.child});

  @override
  State<CoverPage> createState() => _CoverPageState();
}

class _CoverPageState extends State<CoverPage> {
  final _moved = ValueNotifier(0);
  BuildContext? _cover;

  @override
  void dispose() {
    _moved.dispose();
    super.dispose();
  }

  /// where the cover ends, from the top of the page (0 or less once it has scrolled away)
  double _coverEnd() {
    final box = _cover?.findRenderObject(), page = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize || page == null) return 0;
    return box.localToGlobal(Offset(0, box.size.height), ancestor: page).dy;
  }

  bool _scrolled(Notification n) {
    if (n is ScrollUpdateNotification || n is ScrollMetricsNotification) _moved.value++;
    return false;
  }

  @override
  Widget build(BuildContext context) => _CoverScope(
    page: this,
    child: NotificationListener<Notification>(
      onNotification: _scrolled,
      child: ClipPath(
        clipBehavior: Clip.hardEdge,
        clipper: _BelowBar(MediaQuery.paddingOf(context).top, _coverEnd, _moved),
        child: widget.child,
      ),
    ),
  );
}

class _BelowBar extends CustomClipper<Path> {
  final double bar;
  final double Function() coverEnd;
  _BelowBar(this.bar, this.coverEnd, Listenable moved) : super(reclip: moved);

  @override
  Path getClip(Size size) {
    final end = coverEnd();
    if (end >= bar) return Path()..addRect(Offset.zero & size);
    final path = Path()..addRect(Rect.fromLTRB(0, bar, size.width, size.height));
    if (end > 0) path.addRect(Rect.fromLTRB(0, 0, size.width, end));
    return path;
  }

  @override
  bool shouldReclip(_BelowBar old) => old.bar != bar;
}

class _CoverScope extends InheritedWidget {
  final _CoverPageState page;
  const _CoverScope({required this.page, required super.child});

  @override
  bool updateShouldNotify(_CoverScope old) => old.page != page;
}

/// tells the [CoverPage] around it where the cover is
class _CoverMark extends StatefulWidget {
  final Widget child;
  const _CoverMark({required this.child});

  @override
  State<_CoverMark> createState() => _CoverMarkState();
}

class _CoverMarkState extends State<_CoverMark> {
  _CoverPageState? _page;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page = context.dependOnInheritedWidgetOfExactType<_CoverScope>()?.page;
    _page?._cover = context;
  }

  @override
  void deactivate() {
    if (_page?._cover == context) _page?._cover = null;
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _page?._cover = context;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The same cut stone seals the landscape, action buttons and section headings.
void _stone(Canvas canvas, Offset at, double radius, Color color) {
  final r = radius;
  final diamond = Path()
    ..moveTo(0, -r)
    ..lineTo(r * .84, 0)
    ..lineTo(0, r)
    ..lineTo(-r * .84, 0)
    ..close();
  canvas.save();
  canvas.translate(at.dx, at.dy);
  canvas.drawPath(
    diamond,
    Paint()
      ..color = Gilt.bronze
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .52,
  );
  canvas.drawPath(
    diamond,
    Paint()
      ..color = Gilt.light
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .29,
  );
  canvas.drawPath(
    diamond,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(color, Colors.white, .58)!, color, Color.lerp(color, Colors.black, .55)!],
      ).createShader(diamond.getBounds()),
  );
  canvas.drawLine(
    Offset(-r * .45, 0),
    Offset(0, -r * .54),
    Paint()
      ..color = Gilt.paper
      ..strokeWidth = r * .13,
  );
  canvas.restore();
}

class JewelRule extends StatelessWidget {
  final Color jewel;
  const JewelRule({super.key, this.jewel = Gilt.jade});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 4,
    child: OverflowBox(
      minHeight: 28,
      maxHeight: 28,
      child: IgnorePointer(
        child: CustomPaint(size: Size.infinite, painter: _CrestRule(jewel)),
      ),
    ),
  );
}

class _CrestRule extends CustomPainter {
  final Color jewel;
  const _CrestRule(this.jewel);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final line = Rect.fromCenter(center: center, width: size.width, height: 4);
    final metal = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Gilt.bronze, Gilt.light, Gilt.rule],
      ).createShader(line);
    canvas.drawRect(line, metal);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    // Paired, tapered gold leaves on the spine of the page.
    final leaf = Path()
      ..moveTo(3, 9)
      ..quadraticBezierTo(18, -14, 58, -1)
      ..quadraticBezierTo(31, -5, 22, 2)
      ..quadraticBezierTo(12, 10, 3, 9)
      ..close();
    for (final direction in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(direction, 1);
      canvas.drawPath(
        leaf,
        Paint()
          ..color = Gilt.rule
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      canvas.drawPath(
        leaf,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Gilt.light, Gilt.amber, Gilt.bronze],
          ).createShader(leaf.getBounds()),
      );
      canvas.drawLine(const Offset(12, 4), const Offset(26, -2), Paint()..color = Gilt.paper);
      _stone(canvas, const Offset(41, 0), 3.2, Gilt.amber);
      canvas.restore();
    }
    _stone(canvas, Offset.zero, 10, jewel);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CrestRule old) => old.jewel != jewel;
}

/// Inlaid points at the ends of a button or a map frame.
class GiltTrim extends CustomPainter {
  final Color jewel;
  const GiltTrim(this.jewel);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 120) return;
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side < 0 ? size.width : 0, size.height / 2);
      canvas.scale(side, 1);
      final stroke = Paint()
        ..color = Gilt.amber
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      canvas.drawPath(
        Path()
          ..moveTo(4, -13)
          ..lineTo(16, 0)
          ..lineTo(4, 13),
        stroke,
      );
      canvas.drawLine(const Offset(16, 0), const Offset(24, 0), stroke);
      _stone(canvas, const Offset(10, 0), 4.4, jewel);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(GiltTrim old) => old.jewel != jewel;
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

class PortraitCoin extends StatelessWidget {
  final String job;
  final double size;
  const PortraitCoin(this.job, {super.key, required this.size});

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const RadialGradient(colors: [Gilt.jade, Gilt.pine]),
      border: Border.all(color: Gilt.amber, width: 1.5),
    ),
    child: Portrait(job, size: size),
  );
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
