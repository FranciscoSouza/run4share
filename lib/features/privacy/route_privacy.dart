import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/data/database.dart';

/// The choice, as JSON.
const routePrivacyPreference = 'route.privacy';

/// How much of the line is cut off at each end. A share of the route, not a
/// distance (Francisco, 11 Dec 2026: circles of fixed metres ate most of a
/// small map, or all of one run back and forth on one road), so the gap
/// looks the same on every map.
enum RouteCut {
  small(0.03),
  medium(0.06),
  large(0.1);

  const RouteCut(this.share);

  final double share;
}

/// Whether shared routes leave out the parts near the start and the finish,
/// which often are someone's home (Francisco, 10 Dec 2026: off by default,
/// asked the first time a route is used).
@immutable
class RoutePrivacy {
  const RoutePrivacy({
    this.hide = false,
    this.cut = RouteCut.medium,
    this.asked = false,
    this.angle = 0,
  });

  /// Anything unreadable counts as never answered.
  factory RoutePrivacy.parse(String? saved) {
    try {
      if (jsonDecode(saved ?? '') case final Map<String, dynamic> json) {
        return RoutePrivacy(
          hide: json['hide'] == true,
          cut: RouteCut.values.asNameMap()[json['cut']] ??
              // Saved by test versions, in metres.
              switch (json['metres']) {
                200 => RouteCut.small,
                1000 => RouteCut.large,
                _ => RouteCut.medium,
              },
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
  final RouteCut cut;

  /// Answered once, in the sheet or in Settings.
  final bool asked;

  /// How unevenly the two ends are cut, 0 to 2 pi, chosen once per phone:
  /// with equal cuts home would be exactly in the middle of a loop's gap.
  final double angle;

  /// Metres cut off the start and the finish of a route of [length] metres.
  (double, double) cuts(double length) {
    final each = math.max(_least, length * cut.share);
    final more = 0.3 * (angle / (2 * math.pi)).clamp(0.0, 1.0);
    return (each * (1 + more), each * (1.3 - more));
  }

  /// A short walk hides a street's length anyway.
  static const _least = 100.0;

  String toJson() => jsonEncode({
        'hide': hide,
        'cut': cut.name,
        'asked': asked,
        'angle': angle,
      });

  RoutePrivacy copyWith({
    bool? hide,
    RouteCut? cut,
    bool? asked,
    double? angle,
  }) =>
      RoutePrivacy(
        hide: hide ?? this.hide,
        cut: cut ?? this.cut,
        asked: asked ?? this.asked,
        angle: angle ?? this.angle,
      );

  @override
  bool operator ==(Object other) =>
      other is RoutePrivacy &&
      other.hide == hide &&
      other.cut == cut &&
      other.asked == asked &&
      other.angle == angle;

  @override
  int get hashCode => Object.hash(hide, cut, asked, angle);
}

const _metresPerDegree = 111195.0;

/// How far along the line each of [points] is, in metres.
List<double> routeMetres(List<(double, double)> points) {
  if (points.isEmpty) return const [];
  final perLng = _metresPerDegree *
      math.max(0.01, math.cos(points.first.$1 * math.pi / 180));
  final along = <double>[0];
  for (var i = 1; i < points.length; i++) {
    final x = (points[i].$2 - points[i - 1].$2) * perLng;
    final y = (points[i].$1 - points[i - 1].$1) * _metresPerDegree;
    along.add(along.last + math.sqrt(x * x + y * y));
  }
  return along;
}

/// What's left of [points] to draw: the whole line, or the line without its
/// first and last part. The middle always stays, also where it passes the
/// start again. Empty when too little would be left.
List<(double, double)> visibleRoute(
  List<(double, double)> points,
  RoutePrivacy privacy,
) {
  if (points.length < 2) return const [];
  if (!privacy.hide) return points;
  final along = routeMetres(points);
  final length = along.last;
  final (start, end) = privacy.cuts(length);
  final last = length - end;
  if (last - start < length * 0.3 || length <= 0) return const [];
  (double, double) at(double metres) {
    var i = 1;
    while (i < points.length - 1 && along[i] < metres) {
      i++;
    }
    final step = along[i] - along[i - 1];
    final t = step <= 0 ? 0.0 : (metres - along[i - 1]) / step;
    final (a, b) = (points[i - 1], points[i]);
    return (a.$1 + (b.$1 - a.$1) * t, a.$2 + (b.$2 - a.$2) * t);
  }

  return [
    at(start),
    for (final (i, p) in points.indexed)
      if (along[i] > start && along[i] < last) p,
    at(last),
  ];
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

  Future<void> setCut(RouteCut cut) => _save(state.copyWith(cut: cut));

  Future<void> _save(RoutePrivacy next) async {
    state = next;
    await ref
        .read(appDatabaseProvider)
        .writePreference(routePrivacyPreference, next.toJson());
  }
}
