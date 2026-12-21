import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/stickers/extra_sticker_view.dart';
import 'package:run4share/features/strava/strava_demo.dart';
import 'package:run4share/features/strava/strava_models.dart';

/// Sample activities for template and onboarding art, one per sport, with
/// a route, splits and streams from the Laboratory demo generators. Shown
/// only as illustrations; never stored. Figures (Francisco, 16 Nov 2026):
/// the run is onboarding's 10.02 km; hike, ride and walk follow the Home
/// artboards. The workout (Dec 2026) has no distance: 52:14, 743 kcal.
/// Pilates (Dec 2026, approved designs): 52:30, 287 kcal, 104 bpm.
Activity sampleActivityFor(SportKind sport, {required String name}) {
  final (id, type, metres, seconds, heart, climb) = switch (sport) {
    SportKind.hike => (9, 'Hike', 14600.0, 16330, 128.0, 1240.0),
    SportKind.ride => (8, 'Ride', 64300.0, 8165, 141.0, 820.0),
    SportKind.walk => (11, 'Walk', 8400.0, 6048, 104.0, 60.0),
    SportKind.workout => (12, 'WeightTraining', 0.0, 3134, 128.0, 0.0),
    SportKind.pilates => (13, 'Pilates', 0.0, 3150, 104.0, 0.0),
    _ => (7, 'Run', 10020.0, 2816, 152.0, 48.0),
  };
  final start = DateTime.utc(2026, 11, 15, 7, 42);
  final demo = StravaActivity(
    id: id,
    name: name,
    sportType: type,
    startDate: start,
    startDateLocal: start,
    distance: metres,
    movingTime: seconds,
    elapsedTime: seconds + 60,
    averageSpeed: metres / seconds,
    averageHeartrate: heart,
    // The run earned a record, for the Record label.
    prCount: type == 'Run' ? 1 : 0,
    polyline: metres > 0 ? demoRoute(id, metres) : null,
  );
  final workout = metres == 0;
  return Activity(
    id: -id,
    source: ActivitySource.strava,
    name: demo.name,
    sportType: demo.sportType,
    startLocal: demo.startDateLocal,
    startUtc: demo.startDate,
    distance: workout ? null : demo.distance,
    movingTime: demo.movingTime,
    elapsedTime: demo.elapsedTime,
    averageSpeed: workout ? null : demo.averageSpeed,
    averageHeartrate: demo.averageHeartrate,
    calories: switch (type) {
      'Pilates' => 287.0,
      _ when workout => 743.0,
      _ => seconds / 4.4,
    },
    elevationGain: workout ? null : climb,
    prCount: demo.prCount,
    race: false,
    polyline: demo.polyline,
    splitsJson: workout
        ? null
        : encodeSplits(
            metric: demoSplits(demo, 1000),
            standard: demoSplits(demo, 1609.344),
          ),
    // Pilates is calmer: about 104 bpm on average, as in its designs.
    streamsJson: demoStreams(
      demo,
      heartBase: type == 'Pilates' ? 76 : 128,
    ).toJson(),
  );
}

/// The data stickers' view of a sample, built like the editor's.
StickerFacts sampleFactsFor(
  SportKind sport, {
  required String name,
  required Units units,
}) =>
    StickerFacts(activity: sampleActivityFor(sport, name: name), units: units);
