import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';

// Draft of the map video (Dec 2026): the route draws itself while the
// figures count and the splits grow, over a background. The route, streets
// and splits are invented; the app will use the activity's own.

enum MapLayout { side, big }

class MapLook {
  const MapLook({
    required this.id,
    required this.layout,
    required this.accent,
    required this.ink,
    this.top = Colors.black,
    this.bottom = Colors.black,
    this.picture,
    this.streets = true,
    this.hidden = false,
  });

  final String id;
  final MapLayout layout;

  /// The moving part of the route, and the bars.
  final Color accent;

  /// The route behind it, and the text.
  final Color ink;
  final Color top;
  final Color bottom;

  /// A background picture's painter; null: the two colours.
  final void Function(SceneCanvas c)? picture;
  final bool streets;

  /// Leaves out the first and last part of the route.
  final bool hidden;
}

const mapVideoLength = 10;
const _splits = [292, 287, 285, 289, 284, 281, 278, 276, 273, 266];
const _total = 2816;
const _distance = 10.02;

const _points = <(double, double)>[
  (0.30, 0.30), (0.25, 0.36), (0.26, 0.43), (0.19, 0.47), (0.17, 0.55), //
  (0.06, 0.60), (0.15, 0.68), (0.27, 0.71), (0.38, 0.78), (0.47, 0.72),
  (0.54, 0.64), (0.60, 0.70), (0.69, 0.71), (0.76, 0.66), (0.84, 0.66),
  (0.93, 0.71), (0.96, 0.62), (0.90, 0.55), (0.80, 0.54), (0.73, 0.47),
  (0.74, 0.36), (0.66, 0.29), (0.60, 0.19), (0.50, 0.16), (0.46, 0.25),
  (0.40, 0.31), (0.33, 0.26), (0.31, 0.30),
];

/// The route as 600 evenly spaced points, 0 to 1 each way.
final List<Offset> route = () {
  Offset at(int i) {
    final (x, y) = _points[i.clamp(0, _points.length - 1)];
    return Offset(x, y);
  }

  final path = Path()..moveTo(at(0).dx, at(0).dy);
  for (var i = 0; i < _points.length - 1; i++) {
    final (a, b, c, d) = (at(i - 1), at(i), at(i + 1), at(i + 2));
    final p = b + (c - a) / 6;
    final q = c - (d - b) / 6;
    path.cubicTo(p.dx, p.dy, q.dx, q.dy, c.dx, c.dy);
  }
  final metric = path.computeMetrics().single;
  return [
    for (var i = 0; i < 600; i++)
      metric.getTangentForOffset(metric.length * i / 599)!.position,
  ];
}();

String _clock(int s) {
  String two(int v) => v.toString().padLeft(2, '0');
  return s >= 3600
      ? '${s ~/ 3600}:${two(s ~/ 60 % 60)}:${two(s % 60)}'
      : '${s ~/ 60}:${two(s % 60)}';
}

/// Seconds run after [km].
double _secondsAt(double km) {
  var sum = 0.0;
  for (var i = 0; i < _splits.length; i++) {
    if (km <= i + 1) return sum + (km - i) * _splits[i];
    sum += _splits[i];
  }
  return math.min(_total.toDouble(), sum + (km - 10) * 250);
}

void _map(SceneCanvas c, Rect box, double p, double t, MapLook look) {
  final side = box.width;
  Offset at(int i) => box.topLeft + route[i] * side;
  Path part(int from, int to) {
    final path = Path()..moveTo(at(from).dx, at(from).dy);
    for (var i = from + 1; i <= to; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    return path;
  }

  final thick = side / 52;
  if (look.streets) {
    final area = box.inflate(side * 0.06);
    c.canvas
      ..saveLayer(area, Paint())
      ..clipRect(area);
    // A bent grid of streets with gaps, and two main roads.
    Offset bent(double u, double v) =>
        box.topLeft +
        Offset(
              u + math.sin(v * 5 + 1) * 0.07 + v * 0.16 - 0.08,
              v + math.sin(u * 4.2) * 0.08 - u * 0.12 + 0.06,
            ) *
            side;
    final roads = Path();
    final main = Path();
    for (var line = 0; line < 13; line++) {
      for (var piece = 0; piece < 13; piece++) {
        for (final across in const [true, false]) {
          final k = line * 31 + piece * 7 + (across ? 0 : 400);
          final big = line == (across ? 8 : 4);
          if (!big && noise(k) < 0.36) continue;
          final w = (line + noise(line + (across ? 0 : 60)) * 0.5) / 12;
          final road = big ? main : roads;
          for (var s = 0; s <= 4; s++) {
            final l = (piece + s / 4) / 12 - 0.04;
            final at = across ? bent(l, w - 0.04) : bent(w - 0.04, l);
            s == 0 ? road.moveTo(at.dx, at.dy) : road.lineTo(at.dx, at.dy);
          }
        }
      }
    }
    c
      ..stroke(roads, look.ink.withValues(alpha: 0.17), side / 210)
      ..stroke(main, look.ink.withValues(alpha: 0.3), side / 95);
    // Fades out towards the edges.
    c.canvas
      ..drawRect(
        area,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.radial(
            area.center,
            area.width * 0.56,
            const [Colors.black, Colors.black, Colors.transparent],
            const [0, 0.6, 1],
          ),
      )
      ..restore();
  }
  final first = look.hidden ? 52 : 0;
  final last = look.hidden ? 548 : 599;
  final now = (first + (last - first) * p).round().clamp(first + 1, last);
  final from = math.max(first, now - 78);
  c
    ..stroke(part(first, last), look.ink.withValues(alpha: 0.2), thick * 2.6)
    ..stroke(part(first, now), look.ink, thick);
  if (p < 1) {
    c.stroke(part(from, now), look.accent, thick * 1.15);
  } else {
    c.stroke(part(first, now), look.accent, thick * 1.15);
  }
  final dot = at(now);
  final pulse = (t * 1.2) % 1;
  if (!look.hidden) c.circle(at(0).dx, at(0).dy, thick * 1.1, look.ink);
  c
    ..circle(
      dot.dx,
      dot.dy,
      thick * (2 + pulse * 2.6),
      look.accent.withValues(alpha: 0.35 * (1 - pulse)),
    )
    ..circle(dot.dx, dot.dy, thick * 1.9, Colors.white)
    ..circle(dot.dx, dot.dy, thick * 1.35, look.accent);
}

void _bars(
  SceneCanvas c,
  double x,
  double base,
  double width,
  double height,
  double km,
  MapLook look,
) {
  final w = width / _splits.length;
  for (var i = 0; i < _splits.length; i++) {
    final grown = easeOut(span(km, i.toDouble(), i + 1));
    if (grown <= 0) continue;
    final h = height * (0.5 + (292 - _splits[i]) / 26 * 0.5) * grown;
    final left = x + i * w;
    final bar = Rect.fromLTWH(left, base - h, w - 3, h);
    c.canvas.drawRect(
      bar,
      Paint()
        ..shader = ui.Gradient.linear(bar.topLeft, bar.bottomLeft, [
          look.accent.withValues(alpha: 0.95),
          look.accent.withValues(alpha: 0.12),
        ]),
    );
    c
      ..rect(left, base - h, w - 3, 2.5, look.ink)
      ..faded(
        span(grown, 0.75, 1),
        () => c.group(
          () => c.text(
            0,
            0,
            14,
            _clock(_splits[i]),
            color: look.ink,
            align: TextAlign.end,
          ),
          x: left + (w - 3) / 2 + 5,
          y: base - h + 7,
          turn: -90,
        ),
      );
  }
}

void paintMapVideo(SceneCanvas c, double t, MapLook look) {
  const all = Rect.fromLTWH(0, 0, 360, 640);
  if (look.picture case final picture?) {
    picture(c);
    // Shade where the figures and the map sit.
    c.canvas.drawRect(
      all,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(0, 640),
          look.layout == MapLayout.side
              ? const [Color(0x80000000), Color(0x0D000000), Color(0xC0000000)]
              : const [Color(0x99000000), Color(0x40000000), Color(0xB3000000)],
          const [0, 0.45, 1],
        ),
    );
  } else {
    c.canvas.drawRect(
      all,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(0, 640),
          [look.top, look.bottom],
        ),
    );
  }
  final p = easeInOut(span(t, 0.4, mapVideoLength - 1.8)) * 0.25 +
      span(t, 0.4, mapVideoLength - 1.8) * 0.75;
  final km = _distance * p;
  final seconds = p >= 1 ? _total : _secondsAt(km).round();
  final i = math.min(9, km.floor());
  final pace = p >= 1
      ? 281
      : (_splits[i] + math.sin(km * 5) * 7 + math.sin(km * 13) * 3).round();
  final stats = [
    (km.toStringAsFixed(2), 'KM', 'DISTANCE'),
    (_clock(pace), '/KM', 'PACE'),
    (_clock(seconds), '', 'TIME'),
  ];
  c
    ..text(
      24,
      56,
      29,
      'MORNING RUN',
      weight: FontWeight.w800,
      italic: true,
      align: TextAlign.start,
      color: look.ink,
    )
    ..text(
      24,
      74,
      13,
      '15 NOV 2026 · 07:42',
      weight: FontWeight.w600,
      align: TextAlign.start,
      spacing: 1,
      color: look.ink,
    );
  if (look.layout == MapLayout.side) {
    _bars(c, 24, 216, 312, 104, km, look);
    for (final (n, (value, unit, label)) in stats.indexed) {
      final y = 446.0 + n * 56;
      c
        ..rect(24, y - 25, 3.5, 40, look.accent, r: 2)
        ..text(
          36,
          y,
          34,
          value,
          align: TextAlign.start,
          color: look.ink,
          maxWidth: 84,
        )
        ..text(
          36,
          y + 15,
          11,
          unit.isEmpty || unit == '/KM' && label != 'PACE'
              ? label
              : '$label $unit',
          weight: FontWeight.w600,
          spacing: 1.2,
          align: TextAlign.start,
          color: look.ink,
        );
    }
    _map(c, const Rect.fromLTWH(138, 398, 204, 204), p, t, look);
  } else {
    figure(c, 176, 118, km.toStringAsFixed(2), color: look.ink, x: 180);
    caption(c, 200, 'KILOMETRES', color: look.ink);
    _map(c, const Rect.fromLTWH(34, 186, 292, 292), p, t, look);
    for (final (n, (value, unit, label)) in [
      stats[2],
      stats[1],
      ('${(128 + 26 * p + math.sin(km * 4) * 3).round()}', '', 'HEART RATE'),
    ].indexed) {
      c
        ..text(76 + n * 104, 520, 38, value, color: look.ink, maxWidth: 96)
        ..text(
          76 + n * 104,
          537,
          11,
          unit.isEmpty ? label : '$label $unit',
          weight: FontWeight.w600,
          spacing: 1.2,
          color: look.ink,
        );
    }
  }
  c.text(
    344,
    626,
    17,
    'run4share',
    weight: FontWeight.w800,
    italic: true,
    align: TextAlign.end,
    color: look.ink,
  );
}
