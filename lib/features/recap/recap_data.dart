import 'dart:math' as math;

import 'package:run4share/app/material.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/recap/recap.dart';
import 'package:run4share/features/stickers/polyline.dart';

/// A real route, small enough to draw hundreds of: [points] evenly spaced
/// along it, once from its start and once centred.
class RecapRoute {
  RecapRoute._(this.fromStart, this.centred);

  /// Null when it's too short, or nothing is left with its ends hidden.
  static RecapRoute? of(String? polyline, RoutePrivacy privacy) {
    if (polyline == null) return null;
    final route = visibleRoute(decodePolyline(polyline), privacy);
    if (route.length < 2) return null;
    final along = routeMetres(route);
    if (along.last < 50) return null;
    // Degrees of longitude are shorter away from the equator.
    final wide = math.cos(route.first.$1 * math.pi / 180);
    final flat = <Offset>[];
    var i = 1;
    for (var n = 0; n <= points; n++) {
      final at = along.last * n / points;
      while (i < route.length - 1 && along[i] < at) {
        i++;
      }
      final step = along[i] - along[i - 1];
      final t = step <= 0 ? 0.0 : ((at - along[i - 1]) / step).clamp(0.0, 1.0);
      final (a, b) = (route[i - 1], route[i]);
      flat.add(
        Offset(
          (a.$2 + (b.$2 - a.$2) * t) * wide,
          -(a.$1 + (b.$1 - a.$1) * t),
        ),
      );
    }
    final start = flat.first;
    final moved = [for (final p in flat) p - start];
    final reach = moved.map((p) => p.distance).reduce(math.max);
    final middle = moved.reduce((a, b) => a + b);
    if (reach < 1e-9) return null;
    final (c, s) = (
      math.cos(-middle.direction),
      math.sin(-middle.direction),
    );
    final box = moved.fold(
      Rect.zero,
      (r, p) => r.expandToInclude(p & Size.zero),
    );
    return RecapRoute._(
      RecapLine([
        for (final p in moved)
          Offset(p.dx * c - p.dy * s, p.dx * s + p.dy * c) / reach,
      ]),
      RecapLine([
        for (final p in moved) (p - box.center) / box.longestSide,
      ]),
    );
  }

  static const points = 72;

  /// From 0,0, heading right, its furthest point 1 away.
  final RecapLine fromStart;

  /// Around 0,0, its longer side 1.
  final RecapLine centred;
}

/// A line and its whole path, worked out once.
class RecapLine {
  RecapLine(this.points) : whole = Path()..addPolygon(points, false);

  final List<Offset> points;
  final Path whole;

  /// The first [part] (0 to 1) of it, and where that ends.
  (Path, Offset) upTo(double part) {
    final at = (points.length - 1) * part.clamp(0.0, 1.0);
    final i = at.floor();
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var j = 1; j <= i; j++) {
      path.lineTo(points[j].dx, points[j].dy);
    }
    if (i >= points.length - 1) return (path, points.last);
    final tip = Offset.lerp(points[i], points[i + 1], at - i)!;
    path.lineTo(tip.dx, tip.dy);
    return (path, tip);
  }
}

class RecapWorkout {
  const RecapWorkout({
    required this.day,
    required this.start,
    required this.metres,
    required this.seconds,
    required this.climb,
    required this.route,
    required this.sport,
  });

  /// From 0, the first day of the recap.
  final int day;
  final DateTime start;
  final double metres;
  final int seconds;
  final double climb;
  final RecapRoute? route;
  final SportKind sport;
}

/// Everything a recap shows, worked out once from the user's workouts.
class RecapData {
  RecapData(this.span, this.workouts)
      : metres = workouts.fold(0, (sum, w) => sum + w.metres),
        seconds = workouts.fold(0, (sum, w) => sum + w.seconds),
        climb = workouts.fold(0, (sum, w) => sum + w.climb);

  factory RecapData.of(
    Recap recap,
    List<Activity> all,
    RoutePrivacy privacy,
  ) {
    final span = recap.span;
    return RecapData(span, [
      for (final a in recap.workoutsOf(all))
        RecapWorkout(
          day: span.dayOf(a.startLocal)!,
          start: a.startLocal,
          metres: a.distance ?? 0,
          seconds: a.movingTime,
          climb: a.elevationGain ?? 0,
          route: RecapRoute.of(a.polyline, privacy),
          sport: sportKindOf(a.sportType),
        ),
    ]);
  }

  final RecapSpan span;

  /// Oldest first.
  final List<RecapWorkout> workouts;
  final double metres;
  final int seconds;
  final double climb;

  /// A route is on it: its ends may be worth hiding.
  bool get drawsRoutes => workouts.any((w) => w.route != null);

  /// Enough for the styles made of routes, sized by distance.
  bool get hasRoutes => byDistance && drawsRoutes;

  /// Null when there's more than one.
  SportKind? get onlySport {
    final sports = {for (final w in workouts) w.sport};
    return sports.length == 1 ? sports.single : null;
  }

  /// By time when nothing has a distance.
  bool get byDistance => metres > 0;
  double measure(RecapWorkout w) =>
      byDistance ? w.metres : w.seconds.toDouble();

  late final RecapWorkout longest =
      workouts.reduce((a, b) => measure(b) > measure(a) ? b : a);

  /// Monday 0: how many workouts on each day of the week.
  late final List<int> byWeekday = () {
    final counts = List.filled(7, 0);
    for (final w in workouts) {
      counts[w.start.weekday - 1]++;
    }
    return counts;
  }();

  /// The day with the most workouts; with as many, the one with more time.
  late final int favouriteWeekday = () {
    final time = List.filled(7, 0);
    for (final w in workouts) {
      time[w.start.weekday - 1] += w.seconds;
    }
    var best = 0;
    for (var d = 1; d < 7; d++) {
      final more = byWeekday[d].compareTo(byWeekday[best]);
      if (more > 0 || more == 0 && time[d] > time[best]) best = d;
    }
    return best;
  }();

  /// Weeks for a season, months for longer.
  bool get byMonth => span.days > 100;

  int get groups => byMonth
      ? (span.to.year - span.from.year) * 12 +
          span.to.month -
          span.from.month +
          1
      : (span.days / 7).ceil();

  int groupOf(RecapWorkout w) => byMonth
      ? (w.start.year - span.from.year) * 12 + w.start.month - span.from.month
      : w.day ~/ 7;
}

extension RecapShown on Recap {
  /// Calendar when there's no route for the chosen style to draw.
  Recap shownWith(RecapData data) => style.needsRoutes && !data.hasRoutes
      ? copyWith(style: RecapStyle.calendar)
      : this;
}
