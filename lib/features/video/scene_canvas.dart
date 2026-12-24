import 'dart:math' as math;

import 'package:run4share/app/material.dart';

/// Scenes are drawn in the design's units: 360 x 640 (9:16).
const sceneSize = Size(360, 640);

/// Draws a scene's shapes and text with the design's own numbers: SVG
/// paths, and text placed by its baseline.
class SceneCanvas {
  SceneCanvas(this.canvas, {this.figures = true});

  final Canvas canvas;

  /// False leaves out all text: the user chose a theme instead.
  final bool figures;

  static final Map<String, Path> _paths = {};

  void rect(
    double x,
    double y,
    double w,
    double h,
    Color color, {
    double r = 0,
  }) =>
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        Paint()..color = color,
      );

  void circle(double x, double y, double r, Color color) =>
      canvas.drawCircle(Offset(x, y), r, Paint()..color = color);

  void ellipse(double x, double y, double rx, double ry, Color color) =>
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
        Paint()..color = color,
      );

  /// A path that never changes: parsed once.
  void path(String d, Color color) =>
      shape(_paths.putIfAbsent(d, () => parsePath(d)), color);

  void line(String d, Color color, double width) =>
      stroke(_paths.putIfAbsent(d, () => parsePath(d)), color, width);

  void shape(Path path, Color color) =>
      canvas.drawPath(path, Paint()..color = color);

  void stroke(Path path, Color color, double width) => canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

  /// [draw] moved, then turned (degrees), then scaled.
  void group(
    VoidCallback draw, {
    double x = 0,
    double y = 0,
    double turn = 0,
    double scaleX = 1,
    double? scaleY,
  }) {
    if (scaleX == 0 || scaleY == 0) return;
    canvas
      ..save()
      ..translate(x, y)
      ..rotate(turn * math.pi / 180)
      ..scale(scaleX, scaleY ?? scaleX);
    draw();
    canvas.restore();
  }

  /// [draw] at [opacity], as one picture.
  void faded(double opacity, VoidCallback draw) {
    if (opacity <= 0) return;
    if (opacity >= 1) {
      draw();
      return;
    }
    canvas.saveLayer(
      null,
      Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
    );
    draw();
    canvas.restore();
  }

  /// [text] on baseline [y]; [x] is its middle, start or end. Squeezed as a
  /// whole to fit [maxWidth], so long figures and languages stay inside.
  /// Returns how wide it is.
  double text(
    double x,
    double y,
    double size,
    String text, {
    Color color = Colors.white,
    FontWeight weight = FontWeight.w700,
    bool italic = false,
    TextAlign align = TextAlign.center,
    double spacing = 0,
    double maxWidth = 340,
  }) {
    if (!figures) return 0;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'BarlowCondensed',
          fontSize: size,
          height: 1,
          fontWeight: weight,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          letterSpacing: spacing,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final k = math.min<double>(1, maxWidth / painter.width);
    final left = switch (align) {
      TextAlign.center => x - painter.width * k / 2,
      TextAlign.end => x - painter.width * k,
      _ => x,
    };
    final baseline =
        painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    group(
      () => painter.paint(canvas, Offset.zero),
      x: left,
      y: y - baseline * k,
      scaleX: k,
    );
    final width = painter.width * k;
    painter.dispose();
    return width;
  }
}

/// The SVG path commands the scenes use: M, L, H, V, Q, T and Z, absolute
/// or relative.
Path parsePath(String d) {
  final path = Path();
  var at = Offset.zero;
  var start = Offset.zero;
  var control = Offset.zero;
  for (final m
      in RegExp('([MLHVQTZmlhvqtz])([^MLHVQTZmlhvqtz]*)').allMatches(d)) {
    final letter = m[1]!;
    final relative = letter == letter.toLowerCase();
    final n = [
      for (final v in RegExp(r'-?(?:\d+\.?\d*|\.\d+)').allMatches(m[2]!))
        double.parse(v[0]!),
    ];
    Offset point(int i) =>
        Offset(n[i], n[i + 1]) + (relative ? at : Offset.zero);
    switch (letter.toUpperCase()) {
      case 'M':
        at = start = control = point(0);
        path.moveTo(at.dx, at.dy);
        for (var i = 2; i + 1 < n.length; i += 2) {
          at = control = point(i);
          path.lineTo(at.dx, at.dy);
        }
      case 'L':
        for (var i = 0; i + 1 < n.length; i += 2) {
          at = control = point(i);
          path.lineTo(at.dx, at.dy);
        }
      case 'H':
        for (final v in n) {
          at = control = Offset(relative ? at.dx + v : v, at.dy);
          path.lineTo(at.dx, at.dy);
        }
      case 'V':
        for (final v in n) {
          at = control = Offset(at.dx, relative ? at.dy + v : v);
          path.lineTo(at.dx, at.dy);
        }
      case 'Q':
        for (var i = 0; i + 3 < n.length; i += 4) {
          control = point(i);
          final to = point(i + 2);
          path.quadraticBezierTo(control.dx, control.dy, to.dx, to.dy);
          at = to;
        }
      case 'T':
        for (var i = 0; i + 1 < n.length; i += 2) {
          control = at * 2 - control;
          final to = point(i);
          path.quadraticBezierTo(control.dx, control.dy, to.dx, to.dy);
          at = to;
        }
      case 'Z':
        path.close();
        at = control = start;
    }
  }
  return path;
}
