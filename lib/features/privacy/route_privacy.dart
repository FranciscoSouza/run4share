import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/data/database.dart';

/// The choice, as JSON.
const routePrivacyPreference = 'route.privacy';

/// How much to hide around the start and the finish, in metres.
const routeHideChoices = [200, 500, 1000];

/// Whether shared routes leave out the parts near the start and the finish,
/// which often are someone's home (Francisco, 10 Dec 2026: off by default,
/// asked the first time a route is used).
@immutable
class RoutePrivacy {
  const RoutePrivacy({
    this.hide = false,
    this.metres = 500,
    this.asked = false,
    this.angle = 0,
  });

  /// Anything unreadable counts as never answered.
  factory RoutePrivacy.parse(String? saved) {
    try {
      if (jsonDecode(saved ?? '') case final Map<String, dynamic> json) {
        final metres = json['metres'];
        return RoutePrivacy(
          hide: json['hide'] == true,
          metres: routeHideChoices.contains(metres) ? metres as int : 500,
          asked: json['asked'] == true,
          angle: (json['angle'] as num?)?.toDouble() ?? 0,
        );
      }
    } on FormatException {
      // Nothing saved yet.
    }
    return const RoutePrivacy();
  }

  final bool hide;
  final int metres;

  /// Answered once, in the sheet or in Settings.
  final bool asked;

  /// Which way the hidden circles are moved off the start and the finish
  /// (radians), chosen once per phone: see [RouteHole].
  final double angle;

  String toJson() => jsonEncode({
        'hide': hide,
        'metres': metres,
        'asked': asked,
        'angle': angle,
      });

  RoutePrivacy copyWith({
    bool? hide,
    int? metres,
    bool? asked,
    double? angle,
  }) =>
      RoutePrivacy(
        hide: hide ?? this.hide,
        metres: metres ?? this.metres,
        asked: asked ?? this.asked,
        angle: angle ?? this.angle,
      );

  @override
  bool operator ==(Object other) =>
      other is RoutePrivacy &&
      other.hide == hide &&
      other.metres == metres &&
      other.asked == asked &&
      other.angle == angle;

  @override
  int get hashCode => Object.hash(hide, metres, asked, angle);
}

/// A hidden circle. Its middle is off the place it hides, so the cut ends of
/// the line don't point at the front door; it is larger to make up for it,
/// so everything within [RoutePrivacy.metres] of the place is always covered.
@immutable
class RouteHole {
  RouteHole((double, double) place, RoutePrivacy privacy)
      : radius = privacy.metres * 1.3,
        centre = _move(place, privacy.metres * 0.3, privacy.angle);

  final (double, double) centre;

  /// In metres.
  final double radius;

  bool covers((double, double) point) {
    final x = (point.$2 - centre.$2) * _metresPerLng(centre.$1);
    final y = (point.$1 - centre.$1) * _metresPerDegree;
    return x * x + y * y <= radius * radius;
  }

  static (double, double) _move(
    (double, double) place,
    double metres,
    double angle,
  ) =>
      (
        place.$1 + metres * math.sin(angle) / _metresPerDegree,
        place.$2 + metres * math.cos(angle) / _metresPerLng(place.$1),
      );
}

const _metresPerDegree = 111195.0;

double _metresPerLng(double lat) =>
    _metresPerDegree * math.max(0.01, math.cos(lat * math.pi / 180));

/// The circles hidden on [points].
List<RouteHole> routeHoles(
  List<(double, double)> points,
  RoutePrivacy privacy,
) =>
    !privacy.hide || points.isEmpty
        ? const []
        : [
            RouteHole(points.first, privacy),
            RouteHole(points.last, privacy),
          ];

/// What's left of [points] to draw: the whole route in one part, or the
/// parts outside the hidden circles, wherever the route passes through
/// them, not only at its ends. Empty when nothing is left.
List<List<(double, double)>> visibleRoute(
  List<(double, double)> points,
  RoutePrivacy privacy,
) {
  if (points.length < 2) return const [];
  final holes = routeHoles(points, privacy);
  if (holes.isEmpty) return [points];
  final parts = <List<(double, double)>>[];
  var part = <(double, double)>[];
  void close() {
    if (part.length > 1) parts.add(part);
    part = [];
  }

  for (var i = 1; i < points.length; i++) {
    final a = points[i - 1];
    final b = points[i];
    (double, double) at(double t) =>
        (a.$1 + (b.$1 - a.$1) * t, a.$2 + (b.$2 - a.$2) * t);
    var from = 0.0;
    for (final (start, end) in _hidden(a, b, holes)) {
      if (start > from) {
        if (part.isEmpty) part.add(at(from));
        part.add(at(start));
      }
      close();
      from = math.max(from, end);
    }
    if (from < 1) {
      if (part.isEmpty) part.add(at(from));
      part.add(b);
    }
  }
  close();
  return parts;
}

/// The stretches of the line from [a] to [b] inside any of [holes], as
/// fractions of it, in order. A long line between two visible points can
/// still cross a hole.
List<(double, double)> _hidden(
  (double, double) a,
  (double, double) b,
  List<RouteHole> holes,
) {
  final found = <(double, double)>[];
  for (final hole in holes) {
    final (lat, lng) = hole.centre;
    final perLng = _metresPerLng(lat);
    final ax = (a.$2 - lng) * perLng;
    final ay = (a.$1 - lat) * _metresPerDegree;
    final dx = (b.$2 - a.$2) * perLng;
    final dy = (b.$1 - a.$1) * _metresPerDegree;
    final c = ax * ax + ay * ay - hole.radius * hole.radius;
    final length = dx * dx + dy * dy;
    if (length == 0) {
      if (c <= 0) found.add((0, 1));
      continue;
    }
    final half = ax * dx + ay * dy;
    final root = half * half - length * c;
    if (root <= 0) continue;
    final start = (-half - math.sqrt(root)) / length;
    final end = (-half + math.sqrt(root)) / length;
    if (end <= 0 || start >= 1) continue;
    found.add((math.max(0, start), math.min(1, end)));
  }
  return found..sort((x, y) => x.$1.compareTo(y.$1));
}

/// The saved choice, read in `main()` before the first frame.
final routePrivacyAtLaunchProvider = Provider<RoutePrivacy>(
  (ref) => const RoutePrivacy(),
);

final routePrivacyProvider =
    NotifierProvider<RoutePrivacyNotifier, RoutePrivacy>(
  RoutePrivacyNotifier.new,
);

class RoutePrivacyNotifier extends Notifier<RoutePrivacy> {
  @override
  RoutePrivacy build() => ref.watch(routePrivacyAtLaunchProvider);

  /// The user's answer, in the sheet or with the switch in Settings.
  Future<void> setHidden({required bool hide}) => _save(
        state.copyWith(
          hide: hide,
          asked: true,
          angle: state.asked
              ? state.angle
              : math.Random.secure().nextDouble() * 2 * math.pi,
        ),
      );

  Future<void> setMetres(int metres) => _save(state.copyWith(metres: metres));

  Future<void> _save(RoutePrivacy next) async {
    state = next;
    await ref
        .read(appDatabaseProvider)
        .writePreference(routePrivacyPreference, next.toJson());
  }
}
