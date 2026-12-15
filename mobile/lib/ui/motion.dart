// How pages come and go. Paper is laid on the desk (it rises gently with subtle depth); a book's page is turned with
// a soft spine shadow and vellum sheen. Bottom tabs glide directionally. With calm motion every transition simplifies
// to a quiet fade or instant switch. Leaving is quicker than arriving.
import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart';

/// A page laid on the desk: it lifts 18 px while settling from 0.986 → 1.0, and the page beneath dims softly.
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
          builder: (_, child) {
            final t = c.value;
            final scale = 0.986 + 0.014 * t;
            return Transform.translate(
              offset: Offset(0, 18 * (1 - t)),
              child: Transform.scale(scale: scale, child: child),
            );
          },
          child: out,
        );
      }
      return _Dim(b, calm, out);
    },
  );
}

/// A page of a book turned: it swings in on its left spine, a soft crease shadow lifting off and a faint vellum sheen
/// passing across the sheet as it lies flat. For the Hall of Laws, Reading Hall, Chronicle, Hikayat and Codex.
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
            final sheen = sin(t * pi) * 0.14;
            return Transform(
              alignment: Alignment.centerLeft,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0011)
                ..rotateY(-(1 - t) * pi * 0.44),
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  child!,
                  IgnorePointer(
                    child: Opacity(
                      opacity: (1 - t) * 0.42,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF1C1B19), Color(0x221C1B19), Color(0x001C1B19)],
                            stops: [0.0, 0.18, 0.48],
                          ),
                        ),
                        child: SizedBox.expand(),
                      ),
                    ),
                  ),
                  if (sheen > 0.005)
                    IgnorePointer(
                      child: Opacity(
                        opacity: sheen,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0x00FFFDF8), Color(0xFFFFFDF8), Color(0x00FFFDF8)],
                              stops: [0.25, 0.55, 0.85],
                            ),
                          ),
                          child: SizedBox.expand(),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
          child: RepaintBoundary(child: child),
        ),
      );
    },
  );
}

/// Directional cross-fade + subtle 16 px folio glide for switching top-level tabs or Guild sub-tabs.
class TabSlideTransition extends StatelessWidget {
  final int index;
  final int previousIndex;
  final Widget child;
  const TabSlideTransition({
    super.key,
    required this.index,
    required this.previousIndex,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final calm = Look.of(context).calm;
    final dir = index >= previousIndex ? 1.0 : -1.0;
    return AnimatedSwitcher(
      duration: Dur.of(Dur.enter, calm),
      reverseDuration: Dur.of(Dur.out, calm),
      switchInCurve: Ease.ink,
      switchOutCurve: Ease.out,
      transitionBuilder: (child, anim) {
        if (calm) return FadeTransition(opacity: anim, child: child);
        final incoming = child.key == ValueKey(index);
        final beginDx = incoming ? 16.0 * dir : -10.0 * dir;
        return FadeTransition(
          opacity: anim,
          child: AnimatedBuilder(
            animation: anim,
            builder: (_, c) => Transform.translate(offset: Offset(beginDx * (1 - anim.value), 0), child: c),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(key: ValueKey(index), child: child),
    );
  }
}

/// the page underneath dims gently while another lies over it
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
                : ColoredBox(color: Color.fromRGBO(20, 17, 14, 0.10 * over.value), child: const SizedBox.expand()),
          ),
        ),
      ],
    );
  }
}
