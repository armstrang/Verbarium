// How pages come and go. Paper is laid on the desk (it rises a little as it appears); a book's page is turned. With
// calm motion either one simply fades in. Leaving is quicker than arriving.
import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart';

/// A page laid on the desk: it rises 24 px while it appears, and the page under it dims a little.
Route<R> paperRoute<R>(BuildContext context, Widget page) {
  final calm = Look.of(context).calm;
  return PageRouteBuilder<R>(
    pageBuilder: (_, _, _) => page,
    transitionDuration: calm ? Dur.beat : Dur.page,
    reverseTransitionDuration: calm ? Dur.beat : Dur.out,
    transitionsBuilder: (_, a, b, child) {
      final c = CurvedAnimation(parent: a, curve: Ease.enter, reverseCurve: Ease.out);
      Widget out = FadeTransition(opacity: c, child: child);
      if (!calm) {
        out = AnimatedBuilder(
          animation: c,
          builder: (_, child) => Transform.translate(offset: Offset(0, 24 * (1 - c.value)), child: child),
          child: out,
        );
      }
      return _Dim(b, calm, out);
    },
  );
}

/// A page of a book turned: it swings in on its left edge, a shadow lifting off it as it lies flat.
/// For the Chronicle's tales, the Hikayat and the book of words.
Route<R> pageTurnRoute<R>(BuildContext context, Widget page) {
  final calm = Look.of(context).calm;
  if (calm) return paperRoute<R>(context, page);
  return PageRouteBuilder<R>(
    pageBuilder: (_, _, _) => page,
    transitionDuration: Dur.turn,
    reverseTransitionDuration: Dur.page,
    transitionsBuilder: (_, a, b, child) {
      final c = CurvedAnimation(parent: a, curve: Ease.enter, reverseCurve: Ease.out);
      return _Dim(
        b,
        false,
        AnimatedBuilder(
          animation: c,
          builder: (_, child) {
            final t = c.value;
            return Transform(
              alignment: Alignment.centerLeft,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(-(1 - t) * pi * 0.48),
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  child!,
                  IgnorePointer(
                    child: Opacity(
                      opacity: (1 - t) * 0.5,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [Color(0xFF1C1B19), Color(0x001C1B19)], stops: [0, .45]),
                        ),
                        child: SizedBox.expand(),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
          child: child,
        ),
      );
    },
  );
}

/// the page underneath dims by 8 % while another lies over it
class _Dim extends StatelessWidget {
  final Animation<double> over;
  final bool calm;
  final Widget child;
  const _Dim(this.over, this.calm, this.child);

  @override
  Widget build(BuildContext context) {
    if (calm) return child;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: over,
            builder: (_, _) => over.value == 0
                ? const SizedBox.shrink()
                : ColoredBox(color: Color.fromRGBO(0, 0, 0, 0.08 * over.value), child: const SizedBox.expand()),
          ),
        ),
      ],
    );
  }
}
