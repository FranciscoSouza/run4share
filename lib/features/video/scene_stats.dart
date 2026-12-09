import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/l10n/l10n.dart';

/// A small figure with its name under it.
typedef SceneStat = ({String value, String label});

/// What a video template writes into its scene, from one activity: the same
/// figures as the stickers ([StickerData]), plus the numbers behind the
/// ones that count up.
@immutable
class SceneStats {
  const SceneStats({
    required this.data,
    required this.l10n,
    required this.units,
    this.distance = 0,
    this.climb = 0,
    this.calories = 0,
  });

  factory SceneStats.of(Activity activity, ActivityFormat format) => SceneStats(
        data: stickerDataFor(activity, format),
        l10n: format.l10n,
        units: format.units,
        distance: (activity.distance ?? 0) / format.metresPerUnit,
        climb: (activity.elevationGain ?? 0) /
            (format.units == Units.km ? 1 : 0.3048),
        calories: activity.calories ?? 0,
      );

  final StickerData data;
  final AppLocalizations l10n;
  final Units units;

  /// In km or miles.
  final double distance;

  /// In metres or feet.
  final double climb;
  final double calories;

  /// For the captions' ICU select.
  String get unit => units == Units.km ? 'km' : 'mi';

  /// [part] (0 to 1) of the distance, "10.02".
  String distanceAt(double part, {int decimals = 2}) => NumberFormat(
        decimals == 1 ? '0.0' : '0.00',
        l10n.localeName,
      ).format(distance * part);

  /// [part] of the climb, "1,240".
  String climbAt(double part) =>
      NumberFormat('#,##0', l10n.localeName).format(climb * part);

  String caloriesAt(double part) =>
      NumberFormat('0', l10n.localeName).format(calories * part);

  String get time => data.stats[Metric.time]!.value;

  /// The figure for [metric] with its name ("PACE /KM"), null without it.
  SceneStat? stat(Metric metric) {
    final stat = data.stats[metric];
    if (stat == null) return null;
    final name = stat.label.toUpperCase();
    return switch (metric) {
      Metric.rate => (
          value: stat.value,
          label: data.sportKind == SportKind.ride
              ? stat.unit!.toUpperCase()
              : '$name ${stat.unit!.toUpperCase()}',
        ),
      Metric.distance => (value: '${stat.value} ${stat.unit}', label: name),
      _ => (value: stat.value, label: name),
    };
  }

  /// The ones of [metrics] this activity has.
  List<SceneStat> row(List<Metric> metrics) => [
        for (final m in metrics)
          if (stat(m) case final s?) s,
      ];
}
