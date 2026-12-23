/// Custom quill-engraved vector glyphs drawn via Canvas (zero external icon packages).
/// Uniform 1.6px round stroke matching IM Fell serif proportions and Shield/Seal line weight.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart';

enum Glyph {
  quill,
  guild,
  scales,
  speaking,
  exam,
  sparring,
  compass,
  helm,
  tome,
  candle,
  lantern,
  astrolabe,
  coin,
  waxCheck,
  crossMark,
  padlock,
  bountyTarget,
  arrowQuill,
  horn,
  chevronDown,
  chevronRight,
  unfold,
  plus,
  minus,
  warning,
  calendar,
  ringOpen,
}

class CodexIcon extends StatelessWidget {
  final Glyph glyph;
  final double size;
  final Color? color;
  final bool active;
  final bool decorative;
  final bool flipX;
  final bool flipY;

  const CodexIcon(
    this.glyph, {
    super.key,
    this.size = 22,
    this.color,
    this.active = false,
    this.decorative = true,
    this.flipX = false,
    this.flipY = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Look.of(context).pal.ink;
    final paint = CustomPaint(
      size: Size.square(size),
      painter: _GlyphPainter(glyph, c, active, flipX, flipY),
    );
    return decorative ? ExcludeSemantics(child: paint) : paint;
  }
}

class _GlyphPainter extends CustomPainter {
  final Glyph glyph;
  final Color color;
  final bool active;
  final bool flipX;
  final bool flipY;
  const _GlyphPainter(this.glyph, this.color, this.active, this.flipX, this.flipY);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final s = size.shortestSide / 24.0;
    canvas.translate(flipX ? size.width : 0, flipY ? size.height : 0);
    canvas.scale(flipX ? -s : s, flipY ? -s : s);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color.withValues(alpha: active ? 0.16 : 0.0)
      ..style = PaintingStyle.fill;

    final solid = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (glyph) {
      case Glyph.quill:
        final p = Path()
          ..moveTo(20, 4)
          ..quadraticBezierTo(11, 5, 7, 13)
          ..lineTo(5, 19)
          ..lineTo(11, 17)
          ..quadraticBezierTo(19, 13, 20, 4)
          ..close();
        if (active) canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        canvas.drawLine(const Offset(5, 19), const Offset(15, 9), stroke);
        canvas.drawLine(const Offset(3.5, 20.5), const Offset(8.5, 20.5), stroke);

      case Glyph.guild:
        final arch = Path()
          ..moveTo(4, 20)
          ..lineTo(4, 11)
          ..quadraticBezierTo(4, 4, 12, 3)
          ..quadraticBezierTo(20, 4, 20, 11)
          ..lineTo(20, 20);
        if (active) canvas.drawPath(arch, fill);
        canvas.drawPath(arch, stroke);
        canvas.drawLine(const Offset(2.5, 20), const Offset(21.5, 20), stroke);
        final pennant = Path()
          ..moveTo(9, 10)
          ..lineTo(15, 10)
          ..lineTo(15, 17)
          ..lineTo(12, 14.5)
          ..lineTo(9, 17)
          ..close();
        if (active) canvas.drawPath(pennant, solid..color = color.withValues(alpha: 0.24));
        canvas.drawPath(pennant, stroke);

      case Glyph.scales:
        canvas.drawLine(const Offset(12, 4), const Offset(12, 20), stroke);
        canvas.drawLine(const Offset(7.5, 20), const Offset(16.5, 20), stroke);
        canvas.drawLine(const Offset(4.5, 7.5), const Offset(19.5, 7.5), stroke);
        // left pan
        final lpan = Path()
          ..moveTo(5.5, 7.5)
          ..lineTo(3, 14)
          ..lineTo(8, 14)
          ..close();
        final rpan = Path()
          ..moveTo(18.5, 7.5)
          ..lineTo(16, 14)
          ..lineTo(21, 14)
          ..close();
        if (active) {
          canvas.drawPath(lpan, fill);
          canvas.drawPath(rpan, fill);
        }
        canvas.drawPath(lpan, stroke);
        canvas.drawPath(rpan, stroke);
        canvas.drawCircle(const Offset(12, 4.5), 1.3, active ? solid : stroke);

      case Glyph.speaking:
        final bubble = Path()
          ..moveTo(4, 6.5)
          ..lineTo(15.5, 6.5)
          ..quadraticBezierTo(17, 6.5, 17, 8)
          ..lineTo(17, 14.5)
          ..quadraticBezierTo(17, 16, 15.5, 16)
          ..lineTo(9, 16)
          ..lineTo(5.5, 19.5)
          ..lineTo(5.5, 16)
          ..lineTo(4, 16)
          ..quadraticBezierTo(2.5, 16, 2.5, 14.5)
          ..lineTo(2.5, 8)
          ..quadraticBezierTo(2.5, 6.5, 4, 6.5)
          ..close();
        if (active) canvas.drawPath(bubble, fill);
        canvas.drawPath(bubble, stroke);
        canvas.drawArc(const Rect.fromLTWH(16.5, 8.5, 4, 5.5), -pi / 3, 2 * pi / 3, false, stroke);
        canvas.drawArc(const Rect.fromLTWH(18, 6.5, 5, 9.5), -pi / 3, 2 * pi / 3, false, stroke);

      case Glyph.exam:
        final scroll = Path()
          ..moveTo(6, 4)
          ..lineTo(17, 4)
          ..lineTo(17, 19.5)
          ..lineTo(6, 19.5)
          ..close();
        if (active) canvas.drawPath(scroll, fill);
        canvas.drawPath(scroll, stroke);
        canvas.drawLine(const Offset(8.5, 8), const Offset(14.5, 8), stroke);
        canvas.drawLine(const Offset(8.5, 11.5), const Offset(14.5, 11.5), stroke);
        canvas.drawCircle(const Offset(16.5, 16.5), 3.2, active ? (Paint()..color = color) : stroke);
        if (!active) canvas.drawCircle(const Offset(16.5, 16.5), 1.1, solid);

      case Glyph.sparring:
        canvas.drawLine(const Offset(5, 19), const Offset(18, 6), stroke);
        canvas.drawLine(const Offset(19, 19), const Offset(6, 6), stroke);
        canvas.drawLine(const Offset(4.5, 15.5), const Offset(8.5, 19.5), stroke);
        canvas.drawLine(const Offset(19.5, 15.5), const Offset(15.5, 19.5), stroke);
        canvas.drawLine(const Offset(18, 6), const Offset(19.5, 4.5), stroke);
        canvas.drawLine(const Offset(6, 6), const Offset(4.5, 4.5), stroke);

      case Glyph.compass:
        canvas.drawCircle(const Offset(12, 12), 8.8, active ? fill : stroke);
        if (active) canvas.drawCircle(const Offset(12, 12), 8.8, stroke);
        final star = Path()
          ..moveTo(12, 5.5)
          ..lineTo(14.2, 9.8)
          ..lineTo(18.5, 12)
          ..lineTo(14.2, 14.2)
          ..lineTo(12, 18.5)
          ..lineTo(9.8, 14.2)
          ..lineTo(5.5, 12)
          ..lineTo(9.8, 9.8)
          ..close();
        canvas.drawPath(star, stroke);
        final north = Path()
          ..moveTo(12, 5.5)
          ..lineTo(14.2, 9.8)
          ..lineTo(12, 12)
          ..lineTo(9.8, 9.8)
          ..close();
        canvas.drawPath(north, solid);

      case Glyph.helm:
        final dome = Path()
          ..moveTo(5, 13.5)
          ..quadraticBezierTo(5, 4.5, 12, 4.5)
          ..quadraticBezierTo(19, 4.5, 19, 13.5)
          ..lineTo(17.5, 19.5)
          ..lineTo(14, 18.5)
          ..lineTo(14, 14)
          ..lineTo(10, 14)
          ..lineTo(10, 18.5)
          ..lineTo(6.5, 19.5)
          ..close();
        if (active) canvas.drawPath(dome, fill);
        canvas.drawPath(dome, stroke);
        canvas.drawLine(const Offset(12, 4.5), const Offset(12, 15.5), stroke);
        canvas.drawLine(const Offset(6.5, 11.5), const Offset(17.5, 11.5), stroke);

      case Glyph.tome:
        final left = Path()
          ..moveTo(12, 6.5)
          ..quadraticBezierTo(8, 4.5, 3.5, 6)
          ..lineTo(3.5, 18.5)
          ..quadraticBezierTo(8, 17, 12, 19)
          ..close();
        final right = Path()
          ..moveTo(12, 6.5)
          ..quadraticBezierTo(16, 4.5, 20.5, 6)
          ..lineTo(20.5, 18.5)
          ..quadraticBezierTo(16, 17, 12, 19)
          ..close();
        if (active) {
          canvas.drawPath(left, fill);
          canvas.drawPath(right, fill);
        }
        canvas.drawPath(left, stroke);
        canvas.drawPath(right, stroke);
        canvas.drawLine(const Offset(15.5, 6), const Offset(15.5, 12.5), stroke);

      case Glyph.candle:
        final flame = Path()
          ..moveTo(12, 3)
          ..quadraticBezierTo(15, 6.5, 13.8, 8.8)
          ..quadraticBezierTo(12, 10.5, 10.2, 8.8)
          ..quadraticBezierTo(9, 6.5, 12, 3)
          ..close();
        canvas.drawPath(flame, active ? solid : fill);
        canvas.drawPath(flame, stroke);
        canvas.drawRect(const Rect.fromLTWH(9.5, 11, 5, 8.5), stroke);
        canvas.drawLine(const Offset(6.5, 19.5), const Offset(17.5, 19.5), stroke);

      case Glyph.lantern:
        canvas.drawArc(const Rect.fromLTWH(9.5, 2.8, 5, 3.4), pi, pi, false, stroke);
        final body = Path()
          ..moveTo(7.5, 7)
          ..lineTo(16.5, 7)
          ..lineTo(15.5, 16.5)
          ..lineTo(8.5, 16.5)
          ..close();
        if (active) canvas.drawPath(body, fill);
        canvas.drawPath(body, stroke);
        canvas.drawLine(const Offset(12, 9.5), const Offset(12, 14), stroke);
        canvas.drawLine(const Offset(7, 19), const Offset(17, 19), stroke);
        canvas.drawLine(const Offset(4, 11), const Offset(5.5, 11), stroke);
        canvas.drawLine(const Offset(18.5, 11), const Offset(20, 11), stroke);

      case Glyph.astrolabe:
        canvas.drawCircle(const Offset(12, 13), 7.5, stroke);
        canvas.drawCircle(const Offset(12, 13), 4.2, active ? fill : stroke);
        canvas.drawLine(const Offset(12, 3.2), const Offset(12, 5.5), stroke);
        canvas.drawLine(const Offset(7.2, 8.2), const Offset(16.8, 17.8), stroke);
        canvas.drawCircle(const Offset(12, 13), 1.4, solid);

      case Glyph.coin:
        canvas.drawCircle(const Offset(12, 12), 8.5, active ? fill : stroke);
        if (active) canvas.drawCircle(const Offset(12, 12), 8.5, stroke);
        canvas.drawCircle(const Offset(12, 12), 6, stroke..strokeWidth = 1.1);
        stroke.strokeWidth = 1.6;
        final v = Path()
          ..moveTo(9, 8.5)
          ..lineTo(12, 15.8)
          ..lineTo(15, 8.5);
        canvas.drawPath(v, stroke);

      case Glyph.waxCheck:
        final p = Path()
          ..moveTo(4.5, 12.5)
          ..lineTo(9.5, 17.5)
          ..lineTo(19.5, 6.5);
        canvas.drawPath(p, stroke..strokeWidth = 2.0);

      case Glyph.crossMark:
        canvas.drawLine(const Offset(6, 6), const Offset(18, 18), stroke..strokeWidth = 1.9);
        canvas.drawLine(const Offset(18, 6), const Offset(6, 18), stroke);

      case Glyph.padlock:
        canvas.drawArc(const Rect.fromLTWH(8, 4, 8, 9), pi, pi, false, stroke);
        final box = RRect.fromRectAndRadius(const Rect.fromLTWH(5.5, 10, 13, 10), const Radius.circular(2));
        if (active) canvas.drawRRect(box, fill);
        canvas.drawRRect(box, stroke);
        canvas.drawCircle(const Offset(12, 14.5), 1.4, solid);
        canvas.drawLine(const Offset(12, 15.5), const Offset(12, 17.5), stroke);

      case Glyph.bountyTarget:
        canvas.drawCircle(const Offset(12, 12), 8, stroke);
        canvas.drawCircle(const Offset(12, 12), 4.2, stroke);
        canvas.drawCircle(const Offset(12, 12), 1.4, solid);
        canvas.drawLine(const Offset(12, 2.5), const Offset(12, 5.5), stroke);
        canvas.drawLine(const Offset(12, 18.5), const Offset(12, 21.5), stroke);
        canvas.drawLine(const Offset(2.5, 12), const Offset(5.5, 12), stroke);
        canvas.drawLine(const Offset(18.5, 12), const Offset(21.5, 12), stroke);

      case Glyph.arrowQuill:
        canvas.drawLine(const Offset(4.5, 12), const Offset(19.5, 12), stroke);
        canvas.drawLine(const Offset(4.5, 12), const Offset(10.5, 6.5), stroke);
        canvas.drawLine(const Offset(4.5, 12), const Offset(10.5, 17.5), stroke);

      case Glyph.horn:
        final bell = Path()
          ..moveTo(4, 9.5)
          ..lineTo(8.5, 9.5)
          ..lineTo(14.5, 5)
          ..lineTo(14.5, 19)
          ..lineTo(8.5, 14.5)
          ..lineTo(4, 14.5)
          ..close();
        if (active) canvas.drawPath(bell, fill);
        canvas.drawPath(bell, stroke);
        canvas.drawArc(const Rect.fromLTWH(16, 8.5, 3.5, 7), -pi / 3, 2 * pi / 3, false, stroke);
        canvas.drawArc(const Rect.fromLTWH(17.8, 6.2, 4.5, 11.6), -pi / 3, 2 * pi / 3, false, stroke);

      case Glyph.chevronDown:
        final p = Path()
          ..moveTo(6, 9)
          ..lineTo(12, 15)
          ..lineTo(18, 9);
        canvas.drawPath(p, stroke);

      case Glyph.chevronRight:
        final p = Path()
          ..moveTo(9, 6)
          ..lineTo(15, 12)
          ..lineTo(9, 18);
        canvas.drawPath(p, stroke);

      case Glyph.unfold:
        final top = Path()
          ..moveTo(8, 9)
          ..lineTo(12, 5)
          ..lineTo(16, 9);
        final bot = Path()
          ..moveTo(8, 15)
          ..lineTo(12, 19)
          ..lineTo(16, 15);
        canvas.drawPath(top, stroke);
        canvas.drawPath(bot, stroke);

      case Glyph.plus:
        canvas.drawLine(const Offset(12, 6), const Offset(12, 18), stroke);
        canvas.drawLine(const Offset(6, 12), const Offset(18, 12), stroke);

      case Glyph.minus:
        canvas.drawLine(const Offset(6, 12), const Offset(18, 12), stroke);

      case Glyph.warning:
        final tri = Path()
          ..moveTo(12, 4)
          ..lineTo(20, 19)
          ..lineTo(4, 19)
          ..close();
        if (active) canvas.drawPath(tri, fill);
        canvas.drawPath(tri, stroke);
        canvas.drawLine(const Offset(12, 10), const Offset(12, 14), stroke);
        canvas.drawCircle(const Offset(12, 16.5), 0.9, solid);

      case Glyph.calendar:
        final box = RRect.fromRectAndRadius(const Rect.fromLTWH(4, 6, 16, 14), const Radius.circular(1.5));
        if (active) canvas.drawRRect(box, fill);
        canvas.drawRRect(box, stroke);
        canvas.drawLine(const Offset(4, 10.5), const Offset(20, 10.5), stroke);
        canvas.drawLine(const Offset(8, 4), const Offset(8, 7), stroke);
        canvas.drawLine(const Offset(16, 4), const Offset(16, 7), stroke);

      case Glyph.ringOpen:
        canvas.drawCircle(const Offset(12, 12), 7.5, stroke);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph ||
      old.color != color ||
      old.active != active ||
      old.flipX != flipX ||
      old.flipY != flipY;
}
