import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:intl/intl.dart' show NumberFormat;
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_text.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/stickers/chart_data.dart';
import 'package:run4share/features/stickers/food.dart';
import 'package:run4share/features/stickers/polyline.dart';
import 'package:run4share/l10n/l10n.dart';

const _shadow = [
  Shadow(color: Color(0x59000000), blurRadius: 14, offset: Offset(0, 3)),
];

TextStyle _label(double size, Color c) => AppText.label.copyWith(
      fontSize: size,
      letterSpacing: size * 0.12,
      color: c,
      shadows: _shadow,
    );

TextStyle _value(double size, Color c) => AppText.stickerValue.copyWith(
      fontSize: size,
      height: 1,
      color: c,
      shadows: _shadow,
    );

double _metresPerUnit(Units units) => units == Units.km ? 1000 : 1609.344;

/// The shoe and its lifetime distance.
class ShoeSticker extends StatelessWidget {
  const ShoeSticker({
    required this.gear,
    required this.units,
    required this.colour,
    super.key,
  });

  final Gear gear;
  final Units units;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final distance = NumberFormat(
      '#,##0',
      l10n.localeName,
    ).format(gear.distance / _metresPerUnit(units));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(AppIcons.run, size: 120, color: colour, shadows: _shadow),
        const SizedBox(width: 30),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Text(
                gear.name,
                style: _value(58, colour).copyWith(fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                text: distance,
                style: _value(124, colour).copyWith(
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                ),
                children: [
                  TextSpan(
                    text: ' ${units == Units.km ? 'km' : 'mi'}',
                    style: _value(52, colour),
                  ),
                ],
              ),
            ),
            Text(
              l10n.stickerShoeTotal.toUpperCase(),
              style: _label(26, colour),
            ),
          ],
        ),
      ],
    );
  }
}

enum RouteStyle { neon, glow, dotted }

/// Puts a route on a flat box of a given length on its longer side.
class RouteProjection {
  /// [points] are the ones that fill the box.
  RouteProjection(List<(double, double)> points, double box) {
    // Equirectangular projection, longitude scaled by latitude.
    final midLat =
        points.map((p) => p.$1).reduce((a, b) => a + b) / points.length;
    _scaleX = math.cos(midLat * math.pi / 180);
    final xs = points.map((p) => p.$2 * _scaleX);
    final ys = points.map((p) => -p.$1);
    _minX = xs.reduce(math.min);
    _minY = ys.reduce(math.min);
    final w = math.max(xs.reduce(math.max) - _minX, 1e-9);
    final h = math.max(ys.reduce(math.max) - _minY, 1e-9);
    _scale = box / math.max(w, h);
    size = Size(w * _scale, h * _scale);
  }

  late final double _scaleX;
  late final double _minX;
  late final double _minY;
  late final double _scale;
  late final Size size;

  double get perMetre => _scale / 111195;

  Offset offset((double, double) p) =>
      Offset((p.$2 * _scaleX - _minX) * _scale, (-p.$1 - _minY) * _scale);
}

/// The route's shape, without a map, in one of three line styles.
class RouteSticker extends StatelessWidget {
  const RouteSticker({
    required this.polyline,
    required this.style,
    required this.colour,
    this.privacy = const RoutePrivacy(),
    this.frame = RouteFrame.none,
    this.backing = 0,
    super.key,
  });

  final String polyline;

  /// Whether its ends are left out.
  final RoutePrivacy privacy;
  final RouteStyle style;
  final Color colour;

  /// A shape round the route (phase 39), drawn in [colour].
  final RouteFrame frame;

  /// Inside the frame: -1 solid white, 0 none, 1 solid black.
  final double backing;

  static const _box = 720.0;

  /// The frame's line, in the sticker's own 720 units.
  static const frameWidth = 14.0;

  @override
  Widget build(BuildContext context) {
    final route = visibleRoute(decodePolyline(polyline), privacy);
    if (route.isEmpty) return const SizedBox.shrink();
    const margin = 40.0;
    final map = RouteProjection(route, _box);
    final line = CustomPaint(
      size: Size(map.size.width + margin * 2, map.size.height + margin * 2),
      painter: _RoutePainter(
        [for (final p in route) map.offset(p) + const Offset(margin, margin)],
        style,
        colour,
        ends: !privacy.hide,
      ),
    );
    if (frame == RouteFrame.none) return line;
    // Square for every frame, as in the prototype; a circle must reach
    // the route's corners, so it's as wide as the route's diagonal.
    final (w, h) = (map.size.width, map.size.height);
    final inner = frame == RouteFrame.circle
        ? math.sqrt(w * w + h * h)
        : math.max(w, h);
    final side = inner + margin * 2 + frameWidth * 2;
    final edge = BorderSide(color: colour, width: frameWidth);
    return SizedBox.square(
      dimension: side,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: routeBackingColour(backing),
          shape: switch (frame) {
            RouteFrame.circle => CircleBorder(side: edge),
            RouteFrame.rounded => RoundedRectangleBorder(
                side: edge,
                borderRadius: BorderRadius.circular(side * 0.18),
              ),
            _ => RoundedRectangleBorder(side: edge),
          },
        ),
        child: Center(child: line),
      ),
    );
  }
}

/// The fill inside a route frame: white below 0, black above, clear at 0.
Color routeBackingColour(double backing) {
  final amount = backing.abs().clamp(0.0, 1.0);
  if (amount == 0) return const Color(0x00000000);
  final base = backing < 0 ? const Color(0xFFFFFFFF) : const Color(0xFF0D0C0A);
  return base.withValues(alpha: amount);
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter(
    this.points,
    this.style,
    this.colour, {
    required this.ends,
  });

  final List<Offset> points;
  final RouteStyle style;
  final Color colour;

  /// Mark the start and the finish; not when they're hidden.
  final bool ends;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addPolygon(points, false);
    Paint stroke(double width, Color c, {double blur = 0}) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;

    switch (style) {
      case RouteStyle.neon:
        canvas
          ..drawPath(path, stroke(34, colour.withValues(alpha: 0.55), blur: 22))
          ..drawPath(path, stroke(16, colour))
          ..drawPath(
            path,
            stroke(5, Color.lerp(colour, const Color(0xFFFFFFFF), 0.7)!),
          );
      case RouteStyle.glow:
        canvas
          ..drawPath(path, stroke(40, colour.withValues(alpha: 0.3), blur: 28))
          ..drawPath(path, stroke(12, colour));
      case RouteStyle.dotted:
        final dot = Paint()..color = colour;
        for (final metric in path.computeMetrics()) {
          for (var d = 0.0; d < metric.length; d += 26) {
            final at = metric.getTangentForOffset(d)?.position;
            if (at != null) canvas.drawCircle(at, 7, dot);
          }
        }
    }
    if (!ends) return;
    // Start: filled dot; finish: ring.
    canvas
      ..drawCircle(points.first, 18, Paint()..color = colour)
      ..drawCircle(
        points.last,
        16,
        Paint()
          ..color = colour
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8,
      );
  }

  @override
  bool shouldRepaint(_RoutePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.style != style ||
      oldDelegate.colour != colour ||
      oldDelegate.ends != ends;
}

/// The header row every chart shares: name on the left, the headline
/// figure next to it.
class _ChartHeader extends StatelessWidget {
  const _ChartHeader({
    required this.name,
    required this.value,
    required this.colour,
  });

  final String name;
  final String value;
  final Color colour;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(name.toUpperCase(), style: _label(30, colour)),
          const SizedBox(width: 24),
          Text(value, style: _value(64, colour)),
        ],
      );
}

/// Small figures under a chart: one at each end.
class _ChartFooter extends StatelessWidget {
  const _ChartFooter({required this.left, required this.colour});

  final String left;
  final Color colour;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: _chartSize.width,
        child: Text(left, style: _label(26, colour.withValues(alpha: 0.85))),
      );
}

const _chartSize = Size(860, 260);

/// Room above and below the line for the extremes' labels.
const _markBand = 46.0;

/// A figure written on the line, at one of its extremes.
@immutable
class _Mark {
  const _Mark(this.point, this.text, {required this.top});

  final ChartPoint point;
  final String text;

  /// Written above the point (the line's visual top) or below it.
  final bool top;
}

Widget _chart({
  required Widget header,
  required ChartSeries series,
  required Color colour,
  required double minSpan,
  Widget? footer,
  bool inverted = false,
  List<_Mark> marks = const [],
}) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        header,
        const SizedBox(height: 16),
        CustomPaint(
          size: Size(
            _chartSize.width,
            _chartSize.height + (marks.isEmpty ? 0 : _markBand * 2),
          ),
          painter: _LinePainter(
            series,
            colour,
            minSpan: minSpan,
            inverted: inverted,
            marks: marks,
            markStyle: _label(26, colour),
          ),
        ),
        if (footer != null) ...[const SizedBox(height: 10), footer],
      ],
    );

/// Elevation over distance, with the total climb (m or ft).
class ElevationSticker extends StatelessWidget {
  const ElevationSticker({
    required this.chart,
    required this.colour,
    required this.climb,
    super.key,
  });

  final ElevationChart chart;
  final Color colour;

  /// In the chart's unit (m or ft).
  final double climb;

  @override
  Widget build(BuildContext context) {
    final unit = chart.units == Units.km ? 'm' : 'ft';
    return _chart(
      header: _ChartHeader(
        name: context.l10n.chartElevation,
        value: '+${climb.round()} $unit',
        colour: colour,
      ),
      series: chart.series,
      colour: colour,
      // Flat routes stay flat-looking: at least 30 m (100 ft) of range.
      minSpan: chart.units == Units.km ? 30 : 100,
    );
  }
}

/// Heart rate over the activity's time: average on top, the peak and the
/// lowest reading written on the line, the duration underneath.
class HeartRateSticker extends StatelessWidget {
  const HeartRateSticker({
    required this.chart,
    required this.colour,
    super.key,
  });

  final HeartRateChart chart;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _chart(
      header: _ChartHeader(
        name: l10n.chartHeartRate,
        value: l10n.chartAverage('${chart.average.round()} bpm'),
        colour: colour,
      ),
      series: chart.series,
      colour: colour,
      minSpan: 20,
      footer: _ChartFooter(
        left: formatClock(chart.duration),
        colour: colour,
      ),
      marks: [
        _Mark(
          chart.series.highest,
          l10n.chartMax('${chart.max.round()} bpm'),
          top: true,
        ),
        _Mark(
          chart.series.lowest,
          l10n.chartMin('${chart.min.round()} bpm'),
          top: false,
        ),
      ],
    );
  }
}

/// Pace over the activity's time, faster drawn higher; pauses are gaps.
/// The fastest and slowest moments are written on the line.
class PaceSticker extends StatelessWidget {
  const PaceSticker({required this.chart, required this.colour, super.key});

  final PaceChart chart;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final unit = chart.units == Units.km ? '/km' : '/mi';
    return _chart(
      header: _ChartHeader(
        name: l10n.chartPace,
        value: l10n.chartAverage('${formatClock(chart.average)} $unit'),
        colour: colour,
      ),
      series: chart.series,
      colour: colour,
      minSpan: 30,
      inverted: true,
      footer: _ChartFooter(
        left: formatClock(chart.duration),
        colour: colour,
      ),
      // Inverted axis: the fastest point is the line's top.
      marks: [
        _Mark(
          chart.series.lowest,
          l10n.chartBest(formatClock(chart.best), unit),
          top: true,
        ),
        _Mark(
          chart.series.highest,
          l10n.chartSlowest('${formatClock(chart.slowest)} $unit'),
          top: false,
        ),
      ],
    );
  }
}

/// A line with a soft fill under it, drawn segment by segment so gaps
/// (pauses, missing readings) stay gaps.
class _LinePainter extends CustomPainter {
  const _LinePainter(
    this.series,
    this.colour, {
    required this.minSpan,
    this.inverted = false,
    this.marks = const [],
    this.markStyle,
  });

  final ChartSeries series;
  final Color colour;

  /// Extremes written on the line; they get a band above and below it.
  final List<_Mark> marks;
  final TextStyle? markStyle;

  /// Smallest vertical range, so small changes don't look dramatic.
  final double minSpan;

  /// Lower values on top (pace: faster is higher).
  final bool inverted;

  @override
  void paint(Canvas canvas, Size size) {
    final spanX = math.max(series.maxX - series.minX, 1);
    final spanY = math.max(series.maxY - series.minY, minSpan);
    // Centre a short range rather than pinning it to the bottom.
    final floor = series.minY - (spanY - (series.maxY - series.minY)) / 2;
    final band = marks.isEmpty ? 0.0 : _markBand;
    final top = band;
    final bottom = size.height - band;
    Offset at(ChartPoint p) {
      var t = (p.y - floor) / spanY;
      if (inverted) t = 1 - t;
      return Offset(
        (p.x - series.minX) / spanX * size.width,
        bottom - (0.05 + t * 0.9) * (bottom - top),
      );
    }

    final fill = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(0, size.height),
        [colour.withValues(alpha: 0.5), colour.withValues(alpha: 0.05)],
      );
    final stroke = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final segment in series.segments) {
      final points = [for (final p in segment) at(p)];
      final line = Path()..addPolygon(points, false);
      final area = Path.from(line)
        ..lineTo(points.last.dx, size.height)
        ..lineTo(points.first.dx, size.height)
        ..close();
      canvas
        ..drawPath(area, fill)
        ..drawPath(line, stroke);
    }
    for (final mark in marks) {
      final o = at(mark.point);
      canvas
        ..drawCircle(o, 13, Paint()..color = const Color(0x40000000))
        ..drawCircle(o, 10, Paint()..color = colour);
      final text = TextPainter(
        text: TextSpan(text: mark.text, style: markStyle),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final x = (o.dx - text.width / 2).clamp(0.0, size.width - text.width);
      final y = (mark.top ? o.dy - 18 - text.height : o.dy + 18)
          .clamp(0.0, size.height - text.height);
      text.paint(canvas, Offset(x, y));
    }
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) =>
      oldDelegate.series != series ||
      oldDelegate.colour != colour ||
      oldDelegate.inverted != inverted ||
      oldDelegate.marks != marks;
}

/// One bar per km (or mile): taller is faster, the fastest is highlighted.
class SplitsSticker extends StatelessWidget {
  const SplitsSticker({
    required this.json,
    required this.units,
    required this.colour,
    super.key,
  });

  /// {"km": [[metres, seconds, climb], ...], "mi": [...]} as stored.
  final String json;
  final Units units;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final all = jsonDecode(json) as Map<String, dynamic>;
    final unit = _metresPerUnit(units);
    final rows = [
      for (final r in (all[units == Units.km ? 'km' : 'mi'] as List? ?? []))
        (
          ((r as List)[0] as num).toDouble(),
          (r[1] as num).toInt(),
        ),
    ]
        // A short last split would skew the bars; leave it out.
        .where((r) => r.$1 >= unit * 0.5 && r.$2 > 0)
        .toList();
    if (rows.isEmpty) return const SizedBox.shrink();
    final paces = [for (final r in rows) r.$2 / (r.$1 / unit)];
    final best = paces.reduce(math.min);
    final bestIndex = paces.indexOf(best);
    final seconds = best.round();
    final pace =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.chartSplits.toUpperCase(), style: _label(30, colour)),
            const SizedBox(width: 24),
            Text(
              l10n.chartBest(pace, units == Units.km ? '/km' : '/mi'),
              style: _value(56, colour),
            ),
          ],
        ),
        const SizedBox(height: 16),
        CustomPaint(
          size: const Size(860, 280),
          painter: _SplitsPainter(paces, bestIndex, colour),
        ),
      ],
    );
  }
}

class _SplitsPainter extends CustomPainter {
  const _SplitsPainter(this.paces, this.best, this.colour);

  /// Seconds per unit; lower is faster.
  final List<double> paces;
  final int best;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final slowest = paces.reduce(math.max);
    final fastest = paces.reduce(math.min);
    final gap = paces.length > 20 ? 4.0 : 10.0;
    final width = (size.width - gap * (paces.length - 1)) / paces.length;
    for (var i = 0; i < paces.length; i++) {
      // Speed relative to the range, never shorter than a stub.
      final t =
          slowest == fastest ? 1.0 : (slowest - paces[i]) / (slowest - fastest);
      final height = size.height * (0.35 + 0.65 * t);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          i * (width + gap),
          size.height - height,
          width,
          height,
        ),
        Radius.circular(math.min(10, width / 2)),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = i == best ? colour : colour.withValues(alpha: 0.45),
      );
    }
  }

  @override
  bool shouldRepaint(_SplitsPainter oldDelegate) =>
      oldDelegate.paces != paces ||
      oldDelegate.best != best ||
      oldDelegate.colour != colour;
}

/// One horizontal bar per km (or mile), longer is faster, the split's
/// time at the right; a short last split is labelled with its distance,
/// "0.4" or "0.05" (phase 24, "KM Splits").
class SplitBarsSticker extends StatelessWidget {
  const SplitBarsSticker({
    required this.json,
    required this.units,
    required this.colour,
    super.key,
  });

  /// {"km": [[metres, seconds, climb], ...], "mi": [...]} as stored.
  final String json;
  final Units units;
  final Color colour;

  static const _width = 760.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final all = jsonDecode(json) as Map<String, dynamic>;
    final unit = _metresPerUnit(units);
    final rows = [
      for (final r in (all[units == Units.km ? 'km' : 'mi'] as List? ?? []))
        (((r as List)[0] as num).toDouble(), (r[1] as num).toInt()),
    ].where((r) => r.$1 >= unit * 0.05 && r.$2 > 0).toList();
    if (rows.isEmpty) return const SizedBox.shrink();
    final paces = [for (final r in rows) r.$2 / (r.$1 / unit)];
    final fastest = paces.reduce(math.min);
    final slowest = paces.reduce(math.max);
    // Long activities get thinner rows; the figures go when too thin.
    final rowHeight = math.min(52, 1100 / rows.length).toDouble();
    final figures = rowHeight >= 30;
    final part = NumberFormat('0.0#', l10n.localeName);
    String two(int n) => n.toString().padLeft(2, '0');
    String clock(int seconds) => seconds >= 3600
        ? '${seconds ~/ 3600}:${two(seconds % 3600 ~/ 60)}:${two(seconds % 60)}'
        : '${seconds ~/ 60}:${two(seconds % 60)}';
    final text = _label(rowHeight * 0.52, colour);
    return SizedBox(
      width: _width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${l10n.chartSplits} · ${units == Units.km ? 'km' : 'mi'}'
                .toUpperCase(),
            style: _label(30, colour),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < rows.length; i++)
            SizedBox(
              height: rowHeight,
              child: Row(
                children: [
                  SizedBox(
                    width: figures ? 76 : 0,
                    child: figures
                        ? Text(
                            rows[i].$1 < unit * 0.95
                                ? part.format(rows[i].$1 / unit)
                                : '${i + 1}',
                            style: text,
                          )
                        : null,
                  ),
                  Expanded(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      // Fastest full length, slowest never under a third.
                      widthFactor: slowest == fastest
                          ? 1
                          : 0.35 +
                              0.65 * (slowest - paces[i]) / (slowest - fastest),
                      heightFactor: 0.7,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: paces[i] == fastest
                              ? colour
                              : colour.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(rowHeight),
                          boxShadow: const [
                            BoxShadow(color: Color(0x33000000), blurRadius: 8),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: figures ? 140 : 0,
                    child: figures
                        ? Text(
                            clock(rows[i].$2),
                            textAlign: TextAlign.right,
                            style: text,
                          )
                        : null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The calories as food: the food's icon, "≈ 1½ burgers", and the
/// calories under it (phase 25).
class FoodSticker extends StatelessWidget {
  const FoodSticker({
    required this.kcal,
    required this.food,
    required this.colour,
    super.key,
  });

  final double kcal;
  final Food food;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final amount = FoodAmount.of(kcal, food);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 940),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(food.icon, size: 150, color: colour, shadows: _shadow),
          const SizedBox(width: 36),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '≈ ${foodAmountText(l10n, food, amount)}'.toUpperCase(),
                  maxLines: 2,
                  style: _value(96, colour),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n
                      .foodKcalBurned(
                        NumberFormat('#,##0', l10n.localeName).format(kcal),
                      )
                      .toUpperCase(),
                  style: _label(32, colour),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
