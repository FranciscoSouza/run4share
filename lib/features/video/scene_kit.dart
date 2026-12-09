import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_stats.dart';

// What the moving scenes share: timing, figures, weather.

const double tau = math.pi * 2;

/// How far [t] is from [a] to [b], 0 to 1.
double span(double t, double a, double b) =>
    ((t - a) / (b - a)).clamp(0.0, 1.0);

/// Fast, then settling.
double easeOut(double x) => 1 - math.pow(1 - x, 3).toDouble();

/// Slow at both ends.
double easeInOut(double x) => x * x * (3 - 2 * x);

double lerp(double a, double b, double p) => a + (b - a) * p;

/// A fixed "random" 0 to 1 for [i], the same in every frame.
double noise(num i) {
  final v = math.sin(i * 12.9898 + 4.1) * 43758.5453;
  return v - v.floorToDouble();
}

/// Small figures side by side, spread over the width.
void statRow(
  SceneCanvas c,
  double y,
  List<SceneStat> stats, {
  double size = 32,
  double label = 11,
  double spread = 108,
  double x = 180,
  Color color = Colors.white,
}) {
  for (final (i, stat) in stats.indexed) {
    final at = x + (i - (stats.length - 1) / 2) * spread;
    c
      ..text(at, y, size, stat.value, color: color, maxWidth: spread - 10)
      ..text(
        at,
        y + 17,
        label,
        stat.label,
        weight: FontWeight.w600,
        spacing: 1.4,
        color: color,
        maxWidth: spread - 10,
      );
  }
}

void caption(
  SceneCanvas c,
  double y,
  String text, {
  Color color = Colors.white,
  double x = 180,
  double maxWidth = 320,
}) =>
    c.text(
      x,
      y,
      15,
      text,
      weight: FontWeight.w600,
      spacing: 4,
      color: color,
      maxWidth: maxWidth,
    );

/// The scene's big number. A decimal comma hangs below the line, so a
/// number with one is a little smaller and higher (its top stays put),
/// clear of the figures under it.
void figure(
  SceneCanvas c,
  double y,
  double size,
  String text, {
  double x = 176,
  Color color = Colors.white,
  double maxWidth = 324,
}) {
  final comma = text.contains(',');
  c.text(
    x,
    comma ? y - size * 0.049 : y,
    comma ? size * 0.93 : size,
    text,
    weight: FontWeight.w800,
    italic: true,
    color: color,
    maxWidth: comma ? maxWidth * 0.93 : maxWidth,
  );
}

/// [p] (0 to 1) of a time already written out ("52:14", "1:40:48").
String timeAt(String time, double p) {
  final parts = time.split(':').map(int.tryParse).toList();
  if (p >= 1 || parts.contains(null)) return time;
  final all = parts.fold<int>(0, (sum, v) => sum * 60 + v!);
  final now = (all * p).round();
  String two(int v) => v.toString().padLeft(2, '0');
  // As many parts as the final time, so it doesn't jump in width.
  return parts.length > 2
      ? '${now ~/ 3600}:${two(now ~/ 60 % 60)}:${two(now % 60)}'
      : '${now ~/ 60}:${two(now % 60)}';
}

/// Snow over the whole scene; loops in 6 seconds.
void snowfall(
  SceneCanvas c,
  double t, {
  int count = 60,
  double size = 2.6,
  Color color = Colors.white,
  int seed = 0,
}) {
  final flakes = Path();
  for (var i = 0; i < count; i++) {
    final k = i * 3 + seed * 1000;
    final falls = 1 + (noise(k) * 2).floor();
    final y = ((noise(k + 1) + t / 6 * falls) % 1) * 680 - 20;
    final x = noise(k + 2) * 390 - 15 + math.sin(t / 6 * tau * 2 + i) * 9;
    final r = size * (0.5 + noise(k + 0.5));
    flakes.addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
  }
  c.shape(flakes, color);
}

/// A wheel with spokes, turned [turn] degrees.
void wheel(
  SceneCanvas c,
  double x,
  double y,
  double r,
  double turn, {
  int spokes = 8,
  double tyre = 6,
  Color tyreColor = const Color(0xFF14161C),
  Color spokeColor = const Color(0xFFC9D3E2),
  Color? rim,
}) =>
    c.group(x: x, y: y, turn: turn, () {
      final lines = Path();
      for (var i = 0; i < spokes; i++) {
        final a = i * tau / spokes;
        lines
          ..moveTo(0, 0)
          ..lineTo(math.cos(a) * r, math.sin(a) * r);
      }
      Path ring(double r) =>
          Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
      c.stroke(lines, spokeColor, math.max(0.9, tyre * 0.14));
      if (rim != null) c.stroke(ring(r - tyre * 0.85), rim, tyre * 0.7);
      c
        ..stroke(ring(r), tyreColor, tyre)
        ..circle(0, 0, tyre * 0.75, spokeColor);
    });

/// A conifer standing on ([x], [y]), [h] tall.
void pine(
  SceneCanvas c,
  double x,
  double y,
  double h,
  Color color, {
  Color? snow,
}) =>
    c.group(x: x, y: y, scaleX: h / 100, () {
      c
        ..rect(-3, -14, 6, 14, color)
        ..path(
          'M0 -100L17 -66H9L25 -40H14L32 -10H-32L-14 -40H-25L-9 -66H-17Z',
          color,
        );
      if (snow != null) {
        c.path(
          'M0 -100L11 -78L5 -82L0 -76L-6 -83L-11 -78Z '
          'M25 -40L13 -56L6 -48L14 -45Z M32 -10L19 -31L8 -20L19 -16Z '
          'M-25 -40L-14 -55L-9 -47L-16 -46Z M-32 -10L-20 -29L-12 -19L-22 -16Z',
          snow,
        );
      }
    });
