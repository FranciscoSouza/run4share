import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:run4share/app/material.dart';

/// Where a dragged sticker snaps, and the light blue lines that say so
/// (user feedback, Francisco approved 21 Dec 2026): the canvas centre, the
/// safe margins, and the edges and centres of the other stickers.

/// Within this many logical pixels of a guide, the sticker jumps onto it.
const double snapDistance = 6;

/// Once snapped, it lets go only this much further away.
const double releaseDistance = snapDistance + 12;

/// Where Instagram, Strava and the phone put their own buttons over a
/// story, as fractions of the picture. Lines drawn here while dragging.
const EdgeInsets safeMargins = EdgeInsets.fromLTRB(0.06, 0.07, 0.06, 0.12);

/// The guide colour, light blue on any picture.
const Color guideColour = Color(0xFF4CC9FF);

/// What a guide lines up with. `GuideKind.centre` is the canvas centre line.
enum GuideKind { centre, margin, item }

@immutable
class Guide {
  const Guide(this.position, this.kind);

  /// As a fraction of the canvas width (a vertical line) or height.
  final double position;
  final GuideKind kind;

  @override
  bool operator ==(Object other) =>
      other is Guide && other.position == position && other.kind == kind;

  @override
  int get hashCode => Object.hash(position, kind);

  @override
  String toString() => 'Guide($position, $kind)';
}

/// The result of one drag step: where the centre goes, and the lines on.
@immutable
class Snap {
  const Snap(
    this.center, {
    this.vertical,
    this.horizontal,
    this.verticalAnchor,
    this.horizontalAnchor,
  });

  final Offset center;

  /// The vertical line the sticker sits on (its x), or null.
  final Guide? vertical;

  /// The horizontal line (its y), or null.
  final Guide? horizontal;

  /// The part of the sticker on each line.
  final Anchor? verticalAnchor;
  final Anchor? horizontalAnchor;

  bool get any => vertical != null || horizontal != null;
}

/// Lines a sticker can snap to along one axis, as fractions.
List<Guide> guidesAlong({
  required bool vertical,
  required List<Rect> others,
}) {
  final lines = <Guide>[
    const Guide(0.5, GuideKind.centre),
    if (vertical) ...[
      Guide(safeMargins.left, GuideKind.margin),
      Guide(1 - safeMargins.right, GuideKind.margin),
    ] else ...[
      Guide(safeMargins.top, GuideKind.margin),
      Guide(1 - safeMargins.bottom, GuideKind.margin),
    ],
    for (final r in others)
      for (final p in vertical
          ? [r.left, r.center.dx, r.right]
          : [r.top, r.center.dy, r.bottom])
        Guide(p, GuideKind.item),
  ];
  return lines;
}

/// Which part of the sticker sits on a line: its centre or an edge.
enum Anchor { mid, low, high }

/// Snaps one axis. `low`, `mid`, `high` are the sticker's edges and
/// centre at the raw (finger) position; `pixels` is the canvas size along
/// this axis. `held` is the line and the part of the sticker that were on
/// it at the last step: that part keeps the line until it is dragged
/// [releaseDistance] away, unless another part comes closer to a line.
({double shift, Guide? guide, Anchor? anchor}) _snapAxis({
  required double low,
  required double mid,
  required double high,
  required List<Guide> lines,
  required double pixels,
  required (Guide, Anchor)? held,
}) {
  double at(Anchor a) => switch (a) {
        Anchor.mid => mid,
        Anchor.low => low,
        Anchor.high => high,
      };

  Guide? best;
  Anchor? bestAnchor;
  var bestDistance = double.infinity;
  for (final line in lines) {
    for (final a in Anchor.values) {
      final d = (at(a) - line.position).abs() * pixels;
      // The centre line wins ties: it's what people aim for.
      final better = d < bestDistance - 0.01 ||
          (d < bestDistance + 0.01 &&
              line.kind == GuideKind.centre &&
              best?.kind != GuideKind.centre);
      if (d < snapDistance && better) {
        best = line;
        bestAnchor = a;
        bestDistance = d;
      }
    }
  }

  if (held case (final line, final anchor) when lines.contains(line)) {
    final d = (at(anchor) - line.position).abs() * pixels;
    final fresh = best != null && (best != line || bestAnchor != anchor);
    if (d < releaseDistance && !(fresh && bestDistance < d)) {
      return (shift: line.position - at(anchor), guide: line, anchor: anchor);
    }
  }
  if (best == null || bestAnchor == null) {
    return (shift: 0, guide: null, anchor: null);
  }
  return (
    shift: best.position - at(bestAnchor),
    guide: best,
    anchor: bestAnchor,
  );
}

/// Where a sticker whose centre the finger put at [raw] should go.
/// [half] is half its on-screen bounding box, as fractions of the canvas;
/// [others] are the other stickers' boxes; [canvas] the size in pixels.
Snap snapPosition({
  required Offset raw,
  required Size half,
  required List<Rect> others,
  required Size canvas,
  Snap? previous,
}) {
  final x = _snapAxis(
    low: raw.dx - half.width,
    mid: raw.dx,
    high: raw.dx + half.width,
    lines: guidesAlong(vertical: true, others: others),
    pixels: canvas.width,
    held: _held(previous?.vertical, previous?.verticalAnchor),
  );
  final y = _snapAxis(
    low: raw.dy - half.height,
    mid: raw.dy,
    high: raw.dy + half.height,
    lines: guidesAlong(vertical: false, others: others),
    pixels: canvas.height,
    held: _held(previous?.horizontal, previous?.horizontalAnchor),
  );
  return Snap(
    raw + Offset(x.shift, y.shift),
    vertical: x.guide,
    horizontal: y.guide,
    verticalAnchor: x.anchor,
    horizontalAnchor: y.anchor,
  );
}

(Guide, Anchor)? _held(Guide? guide, Anchor? anchor) =>
    guide == null || anchor == null ? null : (guide, anchor);

/// Half the axis-aligned box of a [width] x [height] box turned by
/// [rotation] radians.
Size rotatedHalf(double width, double height, double rotation) {
  final c = math.cos(rotation).abs();
  final s = math.sin(rotation).abs();
  return Size((width * c + height * s) / 2, (width * s + height * c) / 2);
}

/// One light tap when a sticker lands on a line. The phone's own haptics
/// setting decides whether it is felt: there is no switch in the app.
Future<void> guideTap() => defaultTargetPlatform == TargetPlatform.iOS
    ? HapticFeedback.lightImpact()
    : HapticFeedback.selectionClick();

/// Draws the lines a sticker is on, and the safe margins, while dragging.
class GuidePainter extends CustomPainter {
  const GuidePainter(this.snap);

  final Snap snap;

  @override
  void paint(Canvas canvas, Size size) {
    final margin = Paint()
      ..color = const Color(0x59FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final safe = Rect.fromLTRB(
      safeMargins.left * size.width,
      safeMargins.top * size.height,
      (1 - safeMargins.right) * size.width,
      (1 - safeMargins.bottom) * size.height,
    );
    _dashed(canvas, safe, margin);

    final line = Paint()
      ..color = guideColour
      ..strokeWidth = 1.5;
    if (snap.vertical case final g?) {
      final x = g.position * size.width;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    if (snap.horizontal case final g?) {
      final y = g.position * size.height;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  void _dashed(Canvas canvas, Rect r, Paint paint) {
    const dash = 6.0;
    const gap = 5.0;
    void run(Offset a, Offset b) {
      final length = (b - a).distance;
      final step = (b - a) / length;
      for (var d = 0.0; d < length; d += dash + gap) {
        canvas.drawLine(
          a + step * d,
          a + step * math.min(d + dash, length),
          paint,
        );
      }
    }

    run(r.topLeft, r.topRight);
    run(r.topRight, r.bottomRight);
    run(r.bottomRight, r.bottomLeft);
    run(r.bottomLeft, r.topLeft);
  }

  @override
  bool shouldRepaint(GuidePainter old) =>
      old.snap.vertical != snap.vertical ||
      old.snap.horizontal != snap.horizontal;
}
