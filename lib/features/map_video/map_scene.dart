import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:run4share/app/material.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_workout.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';

/// The route draws itself while the figures count and the bars grow, in
/// the approved looks (10 Dec 2026). Route only: no streets yet. Drawn in
/// the scenes' 360 x 640 units, for the previews and the file alike.
class MapScene {
  MapScene._(this.activity, this.workout, this.format)
      : data = stickerDataFor(activity, format);

  /// Null without a route to show.
  static MapScene? of(
    Activity activity,
    ActivityFormat format,
    RoutePrivacy privacy,
  ) {
    final workout = MapWorkout.of(
      activity,
      privacy: privacy,
      units: format.units,
    );
    return workout == null ? null : MapScene._(activity, workout, format);
  }

  final Activity activity;
  final MapWorkout workout;
  final ActivityFormat format;
  final StickerData data;

  bool get _ride => data.sportKind == SportKind.ride;

  /// What this activity has.
  late final Set<MapStat> offered = {
    MapStat.distance,
    MapStat.pace,
    MapStat.time,
    if (workout.heartRate != null) MapStat.heartRate,
    if (workout.climb >= 1) MapStat.climb,
    if (workout.splits.isNotEmpty) MapStat.splits,
  };

  /// How much of the way is done [t] seconds into a video of [length]:
  /// the route is whole for the last second and a half.
  static double progress(double t, double length) {
    final part = span(t, 0.4, length - 1.6);
    return easeInOut(part) * 0.25 + part * 0.75;
  }

  /// [photo] goes behind it unless the background is a colour.
  void paint(
    Canvas canvas,
    Size size,
    double t,
    MapVideo video, {
    ui.Image? photo,
    bool watermark = true,
  }) {
    canvas
      ..save()
      ..scale(size.width / sceneSize.width);
    final c = SceneCanvas(canvas);
    final look = _background(c, video, photo);
    final p = progress(t, video.seconds.toDouble());
    // Figures that jump about change six times a second, so they can be
    // read.
    final calm = workout.at(
      p >= 1 ? 1 : progress((t * 6).floor() / 6, video.seconds.toDouble()),
    );
    final now = workout.at(p);
    final name = activity.name.trim();
    c
      ..text(
        24,
        56,
        29,
        (name.length > 36 ? '${name.substring(0, 35).trim()}…' : name)
            .toUpperCase(),
        weight: FontWeight.w800,
        italic: true,
        align: TextAlign.start,
        color: look.ink,
        maxWidth: 312,
      )
      ..text(
        24,
        74,
        13,
        data.date.toUpperCase(),
        weight: FontWeight.w600,
        align: TextAlign.start,
        spacing: 1,
        color: look.ink,
        maxWidth: 312,
      );
    final stats = [
      for (final s in MapStat.values)
        if (video.stats.contains(s) && offered.contains(s)) s,
    ];
    final splits = stats.remove(MapStat.splits);
    final figures = [for (final s in stats) _figure(s, p, now, calm)];
    final along = workout.distance * p / format.metresPerUnit;
    switch (video.layout) {
      case MapLayout.side:
        if (splits) _bars(c, 216, 104, along, look, times: true);
        _column(c, figures, look);
        _map(c, const Rect.fromLTWH(138, 398, 204, 204), p, t, look);
      case MapLayout.big:
        final distance = stats.contains(MapStat.distance);
        if (distance) {
          figure(
            c,
            176,
            118,
            format.distance(now.distance),
            color: look.ink,
            x: 180,
          );
          caption(
            c,
            200,
            format.l10n.sceneDistance(format.units.name),
            color: look.ink,
          );
          figures.removeAt(0);
        }
        // With nothing above it, higher up.
        _map(
          c,
          Rect.fromLTWH(34, distance ? 198 : 130, 292, distance ? 280 : 320),
          p,
          t,
          look,
        );
        _row(c, figures, look);
        if (splits) _bars(c, 604, 48, along, look, times: false);
    }
    if (watermark) {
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
    canvas.restore();
  }

  MapColour _background(SceneCanvas c, MapVideo video, ui.Image? photo) {
    final all = Offset.zero & sceneSize;
    void shade(List<Color> colours, [List<double>? stops]) => c.canvas.drawRect(
          all,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset.zero,
              all.bottomLeft,
              colours,
              stops,
            ),
        );

    if (mapColourById(video.photoId) case final colour?) {
      shade([colour.top, colour.bottom]);
      return colour;
    }
    if (photo == null) {
      // While it loads.
      c.canvas.drawRect(all, Paint()..color = const Color(0xFF26241F));
    } else {
      final size = Size(photo.width.toDouble(), photo.height.toDouble());
      final crop = alignedCrop(size, video.align);
      c.canvas.drawImageRect(
        photo,
        Rect.fromLTWH(
          crop.left * size.width,
          crop.top * size.height,
          crop.width * size.width,
          crop.height * size.height,
        ),
        all,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    // Where the figures and the map sit.
    final side = video.layout == MapLayout.side;
    shade(
      side
          ? const [Color(0x80000000), Color(0x0D000000), Color(0xC0000000)]
          : const [Color(0x99000000), Color(0x40000000), Color(0xB3000000)],
      const [0, 0.45, 1],
    );
    return side ? _onPhoto : _bigOnPhoto;
  }

  ({String value, String label}) _figure(
    MapStat stat,
    double p,
    MapMoment now,
    MapMoment calm,
  ) {
    final l10n = format.l10n;
    return switch (stat) {
      MapStat.distance => (
          value: format.distance(now.distance),
          label: '${l10n.statDistance} ${format.distanceUnit}',
        ),
      MapStat.pace when _ride => (
          value: format.speed(calm.speed),
          label: format.speedUnit,
        ),
      MapStat.pace => (
          value: format.pace(calm.speed),
          label: '${l10n.statPace} ${format.paceUnit}',
        ),
      MapStat.time => (
          value: timeAt(
            data.stats[Metric.time]!.value,
            workout.seconds == 0 ? 1 : now.seconds / workout.seconds,
          ),
          label: l10n.statTime,
        ),
      MapStat.heartRate => (
          value: '${(calm.heartRate ?? 0).round()}',
          // "Fréquence cardiaque" would be too small to read.
          label: l10n.chartHeartRate.length > 12 ? 'bpm' : l10n.chartHeartRate,
        ),
      MapStat.climb => (
          value: format.elevation(now.climb),
          label: '${l10n.statElevation} ${format.elevationUnit}',
        ),
      MapStat.splits => (value: '', label: ''),
    };
  }

  /// Beside the small map, as tall as it.
  void _column(
    SceneCanvas c,
    List<({String value, String label})> figures,
    MapColour look,
  ) {
    final n = figures.length;
    if (n == 0) return;
    final step = n > 3 ? 204 / n : 56.0;
    final size = switch (n) { > 4 => 28.0, 4 => 31.0, _ => 34.0 };
    final first = 500 - step * (n - 1) / 2 + 2;
    for (final (i, figure) in figures.indexed) {
      final y = first + i * step;
      c
        ..rect(24, y - size * 0.73, 3.5, size * 0.73 + 15, look.accent, r: 2)
        ..text(
          36,
          y,
          size,
          figure.value,
          align: TextAlign.start,
          color: look.ink,
          maxWidth: 88,
        )
        ..text(
          36,
          y + 14,
          11,
          figure.label.toUpperCase(),
          weight: FontWeight.w600,
          spacing: 1.2,
          align: TextAlign.start,
          color: look.ink,
          maxWidth: 92,
        );
    }
  }

  /// Under the big map.
  void _row(
    SceneCanvas c,
    List<({String value, String label})> figures,
    MapColour look,
  ) {
    final n = figures.length;
    final spread = n > 3 ? 320 / n : 104.0;
    for (final (i, figure) in figures.indexed) {
      final x = 180 + (i - (n - 1) / 2) * spread;
      c
        ..text(
          x,
          520,
          n > 3 ? 32 : 38,
          figure.value,
          color: look.ink,
          maxWidth: spread - 8,
        )
        ..text(
          x,
          537,
          11,
          figure.label.toUpperCase(),
          weight: FontWeight.w600,
          spacing: 1.2,
          color: look.ink,
          maxWidth: spread - 8,
        );
    }
  }

  /// One bar for each split, taller when faster, growing as the route
  /// passes it.
  void _bars(
    SceneCanvas c,
    double base,
    double height,
    double along,
    MapColour look, {
    required bool times,
  }) {
    final splits = workout.splits;
    final paces = [for (final s in splits) s.secondsPerUnit];
    final slowest = paces.reduce(math.max);
    // Even splits stay nearly even.
    final range = math.max(
      slowest - paces.reduce(math.min),
      slowest * 0.06,
    );
    // A short workout doesn't get planks.
    final w = math.min<double>(312 / splits.length, 62);
    final gap = w > 12 ? 3.0 : 1.2;
    final left = 24 + (312 - w * splits.length) / 2;
    final onBar = look.accent.computeLuminance() > 0.35
        ? const Color(0xFF0D0C0A)
        : Colors.white;
    for (final (i, split) in splits.indexed) {
      final grown = easeOut(span(along, split.from, split.to - 0.02));
      if (grown <= 0) continue;
      final h = height *
          (0.5 + (slowest - split.secondsPerUnit) / range * 0.5) *
          grown;
      final bar = Rect.fromLTWH(left + i * w, base - h, w - gap, h);
      c.canvas.drawRect(
        bar,
        Paint()
          ..shader = ui.Gradient.linear(
            bar.topLeft,
            bar.bottomLeft,
            [
              look.accent.withValues(alpha: 0.95),
              look.accent.withValues(alpha: 0.75),
              look.accent.withValues(alpha: 0.12),
            ],
            const [0, 0.55, 1],
          ),
      );
      c.rect(bar.left, bar.top, bar.width, 2.5, look.ink);
      if (!times || w < 14) continue;
      c.faded(
        span(grown, 0.75, 1),
        () => c.group(
          () => c.text(
            0,
            0,
            math.min(14, w * 0.6),
            _ride
                ? format.speed(format.metresPerUnit / split.secondsPerUnit)
                : format.duration(split.secondsPerUnit.round()),
            color: onBar,
            align: TextAlign.end,
            maxWidth: math.max(20, h - 12),
          ),
          x: bar.center.dx + 5,
          y: bar.top + 7,
          turn: -90,
        ),
      );
    }
  }

  void _map(SceneCanvas c, Rect area, double p, double t, MapColour look) {
    final side = area.shortestSide;
    final box = Rect.fromCenter(center: area.center, width: side, height: side);
    final points = workout.points;
    Offset at(int i) => box.topLeft + points[i] * side;
    final last = points.length - 1;
    final now = math.max(1, (last * p).round());
    Path part(int from, int to) {
      final path = Path()..moveTo(at(from).dx, at(from).dy);
      for (var i = from + 1; i <= to; i++) {
        final point = at(i);
        workout.breaks.contains(i)
            ? path.moveTo(point.dx, point.dy)
            : path.lineTo(point.dx, point.dy);
      }
      return path;
    }

    final thick = side / 52;
    final done = part(0, now);
    c
      ..stroke(
        _whole.putIfAbsent(area, () => part(0, last)),
        look.ink.withValues(alpha: 0.2),
        thick * 2.6,
      )
      ..stroke(done, look.ink, thick)
      ..stroke(
        // Its newest part, then all of it.
        p < 1 ? part(math.max(0, now - points.length ~/ 8), now) : done,
        look.accent,
        thick * 1.15,
      );
    final dot = at(now);
    final pulse = (t * 1.2) % 1;
    if (workout.wholeRoute) {
      c.circle(at(0).dx, at(0).dy, thick * 1.1, look.ink);
    }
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

  final Map<Rect, Path> _whole = {};
}

const _onPhoto = MapColour(
  'photo',
  swatch: Colors.black,
  top: Colors.black,
  bottom: Colors.black,
  ink: Colors.white,
  accent: Color(0xFFFFC27A),
);

const _bigOnPhoto = MapColour(
  'photo-big',
  swatch: Colors.black,
  top: Colors.black,
  bottom: Colors.black,
  ink: Colors.white,
  accent: Color(0xFFFF7A45),
);
