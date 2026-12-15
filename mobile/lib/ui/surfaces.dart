/// Shared Tactile Illuminated Codex surfaces: letterpress folio cards, vellum banners, diamond dividers, and status ribbons.
library;

import 'package:flutter/material.dart';

import 'icons.dart';
import 'theme.dart';
import 'widgets.dart';

class FolioCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool strong;
  final bool elevated;
  final bool goldRim;
  final Color? accentEdge;
  final VoidCallback? onTap;
  final String? label;

  const FolioCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.md),
    this.strong = false,
    this.elevated = false,
    this.goldRim = false,
    this.accentEdge,
    this.onTap,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final bg = elevated ? pal.elevated : pal.field;
    final borderColor = goldRim ? pal.gold : (strong ? pal.ink : pal.line);
    final inner = AnimatedContainer(
      duration: Dur.of(Dur.out, look.calm),
      curve: Ease.ink,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Rad.folio),
        border: Border.all(color: borderColor, width: (strong || goldRim) ? 1.5 : 1),
        boxShadow: pal.dark
            ? [
                if (strong || goldRim)
                  BoxShadow(color: pal.gold.withValues(alpha: 0.14), blurRadius: 10, spreadRadius: 0),
                const BoxShadow(color: Color(0x40000000), offset: Offset(0, 2), blurRadius: 6),
              ]
            : [
                const BoxShadow(color: Color(0x141B1917), offset: Offset(0, 1.5), blurRadius: 3),
                BoxShadow(
                  color: const Color(0x0D1B1917),
                  offset: Offset(0, strong ? 5 : 3),
                  blurRadius: strong ? 12 : 8,
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Rad.folio - 1),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: pal.dark ? pal.gold.withValues(alpha: 0.08) : const Color(0x99FFFDF8),
                width: 1,
              ),
              left: accentEdge == null ? BorderSide.none : BorderSide(color: accentEdge!, width: 3.5),
            ),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    if (onTap == null) return inner;
    return Press(onTap: onTap, label: label, child: inner);
  }
}

class VellumBanner extends StatelessWidget {
  final Widget child;
  final Color? tint;
  final EdgeInsetsGeometry padding;

  const VellumBanner({
    super.key,
    required this.child,
    this.tint,
    this.padding = const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
  });

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final edge = tint ?? look.accent;
    return Container(
      decoration: BoxDecoration(
        color: edge.withValues(alpha: pal.dark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(Rad.folio),
        border: Border.all(color: pal.line),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Rad.folio - 1),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: edge, width: 3)),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class CodexDivider extends StatelessWidget {
  final Color? color;
  final double vertical;

  const CodexDivider({super.key, this.color, this.vertical = Space.md});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final c = color ?? pal.line;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: vertical),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: c)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.xs),
            child: ExcludeSemantics(
              child: Transform.rotate(
                angle: 0.785398,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: pal.field,
                    border: Border.all(color: pal.gold, width: 1.2),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: Container(height: 1, color: c)),
        ],
      ),
    );
  }
}

class StatusRibbon extends StatelessWidget {
  final String text;
  final Color color;
  final Glyph? icon;

  const StatusRibbon({super.key, required this.text, required this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: pal.dark ? 0.16 : 0.1),
        borderRadius: BorderRadius.circular(Rad.folio),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: LayoutBuilder(
        builder: (_, c) {
          final label = Text(text, style: T.body(13.5, color, w: FontWeight.w600));
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                CodexIcon(icon!, size: 15, color: color),
                const SizedBox(width: 6),
              ],
              c.hasBoundedWidth ? Flexible(child: label) : label,
            ],
          );
        },
      ),
    );
  }
}

/// Magnetic sliding-vellum segmented control for 2–3 options (e.g., Guild sub-tabs, TOEFL/IELTS).
class CodexSegmentedBar<V> extends StatelessWidget {
  final List<(V value, String label)> items;
  final V value;
  final ValueChanged<V> onChanged;

  const CodexSegmentedBar({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final idx = items.indexWhere((e) => e.$1 == value).clamp(0, items.length - 1);
    final alignX = items.length <= 1 ? 0.0 : -1.0 + (2.0 * idx / (items.length - 1));

    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: pal.deep,
        borderRadius: BorderRadius.circular(Rad.folio),
        border: Border.all(color: pal.line),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: Dur.of(Dur.enter, look.calm),
            curve: Ease.ink,
            alignment: Alignment(alignX, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / items.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: pal.elevated,
                  borderRadius: BorderRadius.circular(Rad.sharp),
                  border: Border.all(color: pal.borderStrong),
                  boxShadow: pal.dark
                      ? null
                      : const [BoxShadow(color: Color(0x141B1917), offset: Offset(0, 1), blurRadius: 3)],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final (v, label) in items)
                Expanded(
                  child: Press(
                    onTap: () {
                      if (v != value) onChanged(v);
                    },
                    label: label,
                    child: Semantics(
                      selected: v == value,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: AnimatedDefaultTextStyle(
                              duration: Dur.of(Dur.out, look.calm),
                              style: T.body(
                                14,
                                v == value ? pal.ink : pal.muted,
                                w: v == value ? FontWeight.w700 : FontWeight.w500,
                              ),
                              child: Text(label, maxLines: 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact header tier selector pill showing ONLY unlocked tiers (0..maxUnlocked).
class TierPickerPill extends StatelessWidget {
  final int tier;
  final int maxUnlocked;
  final ValueChanged<int> onChanged;
  final String prefix;

  const TierPickerPill({
    super.key,
    required this.tier,
    required this.maxUnlocked,
    required this.onChanged,
    required this.prefix,
  });

  void _openPicker(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final top = maxUnlocked.clamp(0, rankNames.length - 1);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: pal.elevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Rad.frame)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(prefix, style: T.display(22, pal.ink)),
              const SizedBox(height: Space.sm),
              for (var t = 0; t <= top; t++)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.xs),
                  child: Press(
                    onTap: () {
                      Navigator.of(ctx).pop();
                      onChanged(t);
                    },
                    label: rankNames[t],
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: Space.md),
                      decoration: BoxDecoration(
                        color: t == tier ? pal.deep : pal.field,
                        borderRadius: BorderRadius.circular(Rad.folio),
                        border: Border.all(color: t == tier ? look.accent : pal.line, width: t == tier ? 1.5 : 1),
                      ),
                      child: Row(
                        children: [
                          Shield(t, width: 18),
                          const SizedBox(width: Space.sm),
                          Expanded(
                            child: Text(
                              rankNames[t],
                              style: T.body(15.5, pal.ink, w: t == tier ? FontWeight.w700 : FontWeight.w500),
                            ),
                          ),
                          if (t == tier) CodexIcon(Glyph.waxCheck, size: 16, color: look.accent),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final current = tier.clamp(0, rankNames.length - 1);
    final multi = maxUnlocked > 0;
    return Press(
      onTap: multi ? () => _openPicker(context) : null,
      label: '$prefix: ${rankNames[current]}',
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: Space.sm),
        decoration: BoxDecoration(
          color: pal.field,
          borderRadius: BorderRadius.circular(Rad.folio),
          border: Border.all(color: pal.borderStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Shield(current, width: 15),
            const SizedBox(width: 6),
            Text(rankNames[current], style: T.body(13.5, pal.ink, w: FontWeight.w600)),
            if (multi) ...[
              const SizedBox(width: 4),
              CodexIcon(Glyph.chevronDown, size: 14, color: pal.muted),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tactile wax seal entrance: drops gently with [Ease.seal] overshoot when celebrating completion (instant in calm mode).
class WaxSealStamp extends StatelessWidget {
  final double size;
  const WaxSealStamp({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    final calm = Look.of(context).calm;
    if (calm) return Seal(size: size);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Dur.pop,
      curve: Ease.seal,
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: -0.10 * (1 - t),
          child: Transform.scale(scale: 1.35 - 0.35 * t, child: child),
        ),
      ),
      child: RepaintBoundary(child: Seal(size: size)),
    );
  }
}
