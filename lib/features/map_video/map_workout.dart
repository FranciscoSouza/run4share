import 'dart:convert';
import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/stickers/activity_streams.dart';
import 'package:run4share/features/stickers/chart_data.dart';
import 'package:run4share/features/stickers/polyline.dart';

/// One bar: a kilometre or mile, or several when there are too many.
typedef MapSplit = ({double from, double to, double secondsPerUnit});

/// Where the figures are part of the way along. The last moment has the
/// workout's own totals and averages.
typedef MapMoment = ({
  double distance,
  double seconds,
  double speed,
  double? heartRate,
  double climb,
});

/// What a map video draws from one activity: its route, worked out once,
/// and its figures at any part of it.
class MapWorkout {
  MapWorkout._({
    required this.points,
    required this.breaks,
    required this.wholeRoute,
    required this.distance,
    required this.seconds,
    required this.climb,
    required this.heartRate,
    required this.splits,
    required ActivityStreams? streams,
  }) : _streams = streams {
    _along = _distanceAlong();
    _moved = _timeAlong();
    _climbed = _climbAlong();
  }

  /// Null without a route, or when hiding its ends leaves nothing.
  static MapWorkout? of(
    Activity activity, {
    required RoutePrivacy privacy,
    required Units units,
  }) {
    final line = activity.polyline;
    if (line == null) return null;
    final decoded = decodePolyline(line);
    if (decoded.length < 2) return null;
    final (route, metres) = _evenly(decoded);
    if (metres <= 0) return null;
    final holes = routeHoles(decoded, privacy);
    final shown = <(double, double)>[];
    final breaks = <int>{};
    var gap = false;
    for (final p in route) {
      if (holes.any((h) => h.covers(p))) {
        gap = true;
        continue;
      }
      if (gap && shown.isNotEmpty) breaks.add(shown.length);
      gap = false;
      shown.add(p);
    }
    // A handful of points is a dot, not a route.
    if (shown.length < 12) return null;
    final distance = switch (activity.distance) {
      final d? when d > 0 => d,
      _ => metres,
    };
    final heart = activity.averageHeartrate;
    return MapWorkout._(
      points: _fit(shown),
      breaks: breaks,
      wholeRoute: holes.isEmpty,
      distance: distance,
      seconds: activity.movingTime,
      climb: activity.elevationGain ?? 0,
      heartRate: heart != null && heart > 0 ? heart : null,
      splits: _splitsOf(activity.splitsJson, units),
      streams: ActivityStreams.fromJson(activity.streamsJson),
    );
  }

  /// Points along the whole route before any are hidden.
  static const _count = 900;

  /// The visible route, evenly spaced, in a box of 1 by 1 and in its
  /// middle.
  final List<Offset> points;

  /// Points that don't join the one before: something is hidden there.
  final Set<int> breaks;

  /// Nothing is hidden, so the start may be marked.
  final bool wholeRoute;

  /// Metres.
  final double distance;

  /// Moving time.
  final int seconds;

  /// Metres.
  final double climb;

  /// The average, null when it wasn't measured.
  final double? heartRate;

  /// Empty without at least two.
  final List<MapSplit> splits;

  final ActivityStreams? _streams;

  /// How far along (0 to 1), and how much of the moving time and the climb
  /// was done, by the end of each time slice; null without recordings.
  late final List<double>? _along;
  late final List<double>? _moved;
  late final List<double>? _climbed;

  double get _average => seconds > 0 ? distance / seconds : 0;

  MapMoment at(double part) {
    final p = part.clamp(0.0, 1.0);
    if (p >= 1) {
      return (
        distance: distance,
        seconds: seconds.toDouble(),
        speed: _average,
        heartRate: heartRate,
        climb: climb,
      );
    }
    final slice = _sliceAt(p);
    return (
      distance: distance * p,
      seconds: seconds * _read(_moved, slice, p),
      speed: _smooth(slice, _streams?.velocity, 5, minMovingSpeed) ?? _average,
      heartRate: heartRate == null
          ? null
          : _smooth(slice, _streams?.heartRate, 3, 30) ?? heartRate,
      climb: climb * _read(_climbed, slice, p),
    );
  }

  /// The time slice, with a fraction, where [part] of the way is reached.
  double? _sliceAt(double part) {
    final along = _along;
    if (along == null) return null;
    var low = 0;
    var high = along.length - 1;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      along[middle] < part ? low = middle + 1 : high = middle;
    }
    final before = low == 0 ? 0.0 : along[low - 1];
    final step = along[low] - before;
    return low + (step <= 0 ? 0 : ((part - before) / step).clamp(0.0, 1.0));
  }

  static double _read(List<double>? values, double? slice, double otherwise) {
    if (values == null || slice == null) return otherwise;
    final i = slice.floor();
    double value(int i) => i < 0 ? 0 : values[math.min(i, values.length - 1)];
    return value(i - 1) + (value(i) - value(i - 1)) * (slice - i);
  }

  /// The mean of [values] within [reach] slices, at least [lowest]: single
  /// readings jump about.
  static double? _smooth(
    double? slice,
    List<double?>? values,
    int reach,
    double lowest,
  ) {
    if (slice == null || values == null || values.isEmpty) return null;
    var sum = 0.0;
    var weights = 0.0;
    final first = math.max(0, (slice - reach).ceil());
    final last = math.min(values.length - 1, (slice + reach).floor());
    for (var i = first; i <= last; i++) {
      final value = values[i];
      if (value == null || value < lowest) continue;
      final weight = reach + 1 - (slice - i).abs();
      sum += value * weight;
      weights += weight;
    }
    return weights == 0 ? null : sum / weights;
  }

  List<double>? _distanceAlong() {
    final metres = _streams?.distance;
    if (metres == null || metres.length < 2) return null;
    final last = metres.lastWhere((d) => d != null, orElse: () => null);
    if (last == null || last <= 0) return null;
    var sofar = 0.0;
    final along = [
      for (final d in metres)
        sofar = math.max(sofar, ((d ?? 0) / last).clamp(0.0, 1.0)),
    ];
    along[along.length - 1] = 1;
    return along;
  }

  List<double>? _timeAlong() {
    final along = _along;
    if (along == null) return null;
    final moving = _streams!.moving;
    return _shares([
      for (var i = 0; i < along.length; i++)
        if (i < moving.length && moving[i] == false) 0 else 1,
    ]);
  }

  List<double>? _climbAlong() {
    final along = _along;
    final altitude = _streams?.altitude;
    if (along == null || altitude == null || altitude.length != along.length) {
      return null;
    }
    double? before;
    final ups = <double>[];
    for (final a in altitude) {
      ups.add(a == null || before == null ? 0 : math.max(0, a - before));
      before = a ?? before;
    }
    return _shares(ups);
  }

  /// Running totals of [parts], as shares of them all.
  static List<double>? _shares(List<double> parts) {
    final all = parts.fold<double>(0, (a, b) => a + b);
    if (all <= 0) return null;
    var sum = 0.0;
    return [for (final p in parts) (sum += p) / all];
  }

  static List<MapSplit> _splitsOf(String? json, Units units) {
    if (json == null) return const [];
    final unit = metresPerUnit(units);
    final List<(double, double)> rows;
    try {
      final all = jsonDecode(json) as Map<String, dynamic>;
      rows = [
        for (final r in (all[units.name] as List? ?? const []))
          (
            ((r as List)[0] as num) / unit,
            (r[1] as num).toDouble(),
          ),
      ];
    } on Object {
      return const [];
    }
    // More than this and the bars are too thin: several in one.
    final group = (rows.length / 45).ceil();
    final splits = <MapSplit>[];
    var from = 0.0;
    for (var i = 0; i < rows.length; i += group) {
      final some = rows.sublist(i, math.min(i + group, rows.length));
      final length = some.fold<double>(0, (sum, r) => sum + r.$1);
      final seconds = some.fold<double>(0, (sum, r) => sum + r.$2);
      // A short last one would skew the bars.
      if (length >= group * 0.5 && seconds > 0) {
        splits.add(
          (from: from, to: from + length, secondsPerUnit: seconds / length),
        );
      }
      from += length;
    }
    return splits.length < 2 ? const [] : splits;
  }

  /// [_count] points the same distance apart along [line], and its length
  /// in metres.
  static (List<(double, double)>, double) _evenly(
    List<(double, double)> line,
  ) {
    const perDegree = 111195.0;
    final perLng = perDegree * math.cos(line.first.$1 * math.pi / 180);
    final ends = <double>[0];
    for (var i = 1; i < line.length; i++) {
      final x = (line[i].$2 - line[i - 1].$2) * perLng;
      final y = (line[i].$1 - line[i - 1].$1) * perDegree;
      ends.add(ends.last + math.sqrt(x * x + y * y));
    }
    final all = ends.last;
    if (all <= 0) return (line, 0);
    final even = <(double, double)>[];
    var i = 1;
    for (var n = 0; n < _count; n++) {
      final at = all * n / (_count - 1);
      while (i < line.length - 1 && ends[i] < at) {
        i++;
      }
      final length = ends[i] - ends[i - 1];
      final t = length <= 0 ? 0.0 : ((at - ends[i - 1]) / length).clamp(0, 1);
      final (a, b) = (line[i - 1], line[i]);
      even.add((a.$1 + (b.$1 - a.$1) * t, a.$2 + (b.$2 - a.$2) * t));
    }
    return (even, all);
  }

  static List<Offset> _fit(List<(double, double)> route) {
    final scaleX = math.cos(route.first.$1 * math.pi / 180);
    final flat = [for (final (lat, lng) in route) Offset(lng * scaleX, -lat)];
    var box = Rect.fromPoints(flat.first, flat.first);
    for (final p in flat) {
      box = Rect.fromLTRB(
        math.min(box.left, p.dx),
        math.min(box.top, p.dy),
        math.max(box.right, p.dx),
        math.max(box.bottom, p.dy),
      );
    }
    final side = math.max(box.longestSide, 1e-9);
    return [
      for (final p in flat) (p - box.center) / side + const Offset(0.5, 0.5),
    ];
  }
}
