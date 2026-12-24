import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/stickers/polyline.dart';
import 'package:run4share/features/templates/template_samples.dart';

/// Workouts on [count] days before [until], every [every] days, each with
/// its own wobbly loop; every 6th without a route.
List<Activity> recapSamples(
  int count, {
  required DateTime until,
  int every = 1,
  SportKind sport = SportKind.run,
  bool routes = true,
}) =>
    [
      for (var i = 0; i < count; i++)
        () {
          final random = math.Random(i * 7 + 3);
          final day = until.subtract(Duration(days: i * every));
          final km = 4 + random.nextInt(9) + (i % 7 == 0 ? 9 : 0);
          final start = DateTime.utc(day.year, day.month, day.day, 7, 30);
          return sampleActivityFor(sport, name: 'Morning Run').copyWith(
            id: i + 1,
            startLocal: start,
            startUtc: Value(start),
            distance:
                Value(sport == SportKind.workout ? null : km * 1000.0 + 40),
            movingTime: km * 312,
            elevationGain: Value(km * 9.0),
            polyline: Value(routes && i % 6 != 5 ? _loop(random, km) : null),
          );
        }(),
    ];

String _loop(math.Random random, int km) {
  final (a, b, c) =
      (random.nextDouble(), random.nextDouble(), random.nextDouble());
  final open = random.nextDouble() * 1.6;
  final reach = km / 111 / (6.28 - open);
  return encodePolyline([
    for (var i = 0; i <= 160; i++)
      () {
        final t = a * 6 + i / 160 * (6.28 - open);
        final r = reach *
            (1 +
                0.35 * math.sin(2 * t + b * 6) +
                0.18 * math.sin(5 * t + c * 6));
        return (
          51.5 + r * math.sin(t) * (0.5 + b),
          -0.1 + r * math.cos(t) * 1.6 * (0.5 + c),
        );
      }(),
  ]);
}
