import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show StreamProviderFamily;
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/health/health_hub.dart';
import 'package:run4share/features/health/route_metrics.dart';
import 'package:run4share/features/stickers/activity_streams.dart';
import 'package:run4share/features/strava/strava_models.dart';

/// Reads and writes activities, whatever their source.
class ActivityRepository {
  ActivityRepository(this._db);

  final AppDatabase _db;

  $ActivitiesTable get _table => _db.activities;

  /// All activities, newest first, without Health Connect copies of
  /// Strava activities; emits again on every change.
  Stream<List<Activity>> watchAll() => watchEverything().map(hideDuplicates);

  /// Every stored activity, duplicates included.
  Stream<List<Activity>> watchEverything() => (_db.select(_table)
        ..orderBy([
          (a) => OrderingTerm.desc(a.startLocal),
          (a) => OrderingTerm.desc(a.id),
        ]))
      .watch();

  Stream<Activity?> watchById(int id) => (_db.select(
        _table,
      )..where((a) => a.id.equals(id)))
          .watchSingleOrNull();

  /// Stores the splits, per kilometre and per mile, as
  /// {"km": [[metres, seconds, climb], ...], "mi": [...]}.
  Future<void> setSplits(
    int id, {
    required List<StravaSplit> metric,
    required List<StravaSplit> standard,
  }) {
    return (_db.update(_table)..where((a) => a.id.equals(id))).write(
      ActivitiesCompanion(
        splitsJson: Value(encodeSplits(metric: metric, standard: standard)),
      ),
    );
  }

  /// Whether anything at all is stored: an activity of any source.
  Future<bool> any() async =>
      await (_db.select(_table)..limit(1)).getSingleOrNull() != null;

  /// Stores the elevation profile, downsampled to [maxPoints].
  Future<void> setElevation(
    int id,
    List<(double, double)> profile, {
    int maxPoints = 120,
  }) {
    final step =
        profile.length <= maxPoints ? 1 : (profile.length / maxPoints).ceil();
    final points = [
      for (var i = 0; i < profile.length; i += step)
        [profile[i].$1.roundToDouble(), (profile[i].$2 * 10).round() / 10],
    ];
    return (_db.update(_table)..where((a) => a.id.equals(id))).write(
      ActivitiesCompanion(elevationJson: Value(jsonEncode(points))),
    );
  }

  /// Strava activities with photos whose thumbnails aren't cached, or
  /// whose photo count changed since; newest first, none that started
  /// before [since].
  Future<List<Activity>> missingPhotos({
    int limit = 10,
    DateTime? since,
  }) async {
    final candidates = await (_db.select(_table)
          ..where(
            (a) =>
                a.source.equalsValue(ActivitySource.strava) &
                a.photoCount.isBiggerThanValue(0) &
                (since == null
                    ? const Constant(true)
                    : a.startUtc.isBiggerOrEqualValue(since)),
          )
          ..orderBy([(a) => OrderingTerm.desc(a.startLocal)]))
        .get();
    return [
      for (final a in candidates)
        if (photosOf(a).length != a.photoCount || a.photosJson == null) a,
    ].take(limit).toList();
  }

  Future<void> setPhotos(
    int id,
    List<StravaPhoto> photos, {
    required int count,
  }) =>
      (_db.update(_table)..where((a) => a.id.equals(id))).write(
        ActivitiesCompanion(
          photosJson: Value(
            jsonEncode({
              'count': count,
              'photos': [
                for (final p in photos) {'id': p.id, 'url': p.url},
              ],
            }),
          ),
        ),
      );

  Future<void> setStreams(int id, ActivityStreams streams) =>
      (_db.update(_table)..where((a) => a.id.equals(id))).write(
        ActivitiesCompanion(streamsJson: Value(streams.toJson())),
      );

  Future<void> saveGear(StravaGear gear) =>
      _db.into(_db.gearTable).insertOnConflictUpdate(
            GearTableCompanion.insert(
              id: gear.id,
              name: gear.name,
              distance: gear.distance,
            ),
          );

  Future<Gear?> gearById(String id) => (_db.select(
        _db.gearTable,
      )..where((g) => g.id.equals(id)))
          .getSingleOrNull();

  Stream<Gear?> watchGear(String id) => (_db.select(
        _db.gearTable,
      )..where((g) => g.id.equals(id)))
          .watchSingleOrNull();

  Future<void> setSufferScore(int id, double score) =>
      (_db.update(_table)..where((a) => a.id.equals(id))).write(
        ActivitiesCompanion(sufferScore: Value(score)),
      );

  Future<void> setCalories(int id, double calories) =>
      (_db.update(_table)..where((a) => a.id.equals(id))).write(
        ActivitiesCompanion(calories: Value(calories)),
      );

  /// Inserts new Health Connect workouts and updates known ones, with
  /// their route, elevation and splits worked out from the route.
  Future<void> upsertHub(
    List<HubWorkout> workouts, {
    ActivitySource source = ActivitySource.healthConnect,
  }) async {
    for (final w in workouts) {
      final values = ActivitiesCompanion(
        source: Value(source),
        sourceId: Value(w.id),
        name: Value(_hubName(w)),
        sportType: Value(w.sportType),
        startLocal: Value(w.startLocal),
        startUtc: Value(w.startUtc),
        distance: Value(
          (w.distance ?? 0) > 0 ? w.distance : null,
        ),
        movingTime: Value(w.movingTime),
        elapsedTime: Value(w.movingTime),
        averageSpeed: Value(
          (w.distance ?? 0) > 0 && w.movingTime > 0
              ? w.distance! / w.movingTime
              : null,
        ),
        calories: Value(w.calories),
        averageHeartrate: Value(w.averageHeartrate),
        polyline: Value(w.route.length > 1 ? routePolyline(w.route) : null),
      );
      final id = await _db.into(_table).insert(
            values,
            onConflict: DoUpdate(
              (old) => values,
              target: [_table.source, _table.sourceId],
            ),
          );
      final stored = await (_db.select(_table)
            ..where(
              (a) => a.source.equalsValue(source) & a.sourceId.equals(w.id),
            ))
          .getSingleOrNull();
      final rowId = stored?.id ?? id;
      if (w.route.length > 1) {
        final profile = elevationProfile(w.route);
        if (profile.length > 1) await setElevation(rowId, profile);
        await setSplits(
          rowId,
          metric: routeSplits(w.route, 1000),
          standard: routeSplits(w.route, 1609.344),
        );
      }
      await setStreams(rowId, hubStreams(w));
    }
  }

  Future<Activity?> byId(int id) =>
      (_db.select(_table)..where((a) => a.id.equals(id))).getSingleOrNull();

  Future<int> count(ActivitySource source) {
    final expr = _table.id.count();
    final query = _db.selectOnly(_table)
      ..addColumns([expr])
      ..where(_table.source.equalsValue(source));
    return query.getSingle().then((row) => row.read(expr) ?? 0);
  }

  /// IDs Strava already gave us, to tell new activities from known ones.
  Future<Set<String>> knownStravaIds(Iterable<int> ids) async {
    final wanted = ids.map((id) => '$id').toList();
    if (wanted.isEmpty) return {};
    final rows = await (_db.select(_table)
          ..where(
            (a) =>
                a.source.equalsValue(ActivitySource.strava) &
                a.sourceId.isIn(wanted),
          ))
        .get();
    return {for (final row in rows) row.sourceId!};
  }

  /// Start of the oldest Strava activity stored, for fetching older pages.
  Future<DateTime?> oldestStravaStart() async {
    final row = await (_db.select(_table)
          ..where((a) => a.source.equalsValue(ActivitySource.strava))
          ..orderBy([(a) => OrderingTerm.asc(a.startUtc)])
          ..limit(1))
        .getSingleOrNull();
    return row?.startUtc;
  }

  /// Inserts new Strava activities and updates known ones.
  Future<void> upsertStrava(List<StravaActivity> activities) =>
      _db.batch((batch) {
        for (final a in activities) {
          batch.insert(
            _table,
            ActivitiesCompanion.insert(
              source: ActivitySource.strava,
              sourceId: Value('${a.id}'),
              name: a.name,
              sportType: a.sportType,
              startLocal: a.startDateLocal,
              startUtc: Value(a.startDate),
              distance: Value(a.distance > 0 ? a.distance : null),
              movingTime: a.movingTime,
              elapsedTime: Value(a.elapsedTime),
              averageSpeed: Value(a.averageSpeed),
              averageHeartrate: Value(a.averageHeartrate),
              elevationGain: Value(a.totalElevationGain),
              calories: Value(a.calories),
              sufferScore: Value(a.sufferScore),
              prCount: Value(a.prCount),
              race: Value(a.isRace),
              polyline: Value(a.polyline),
              gearId: Value(a.gearId),
              photoCount: Value(a.totalPhotoCount),
            ),
            onConflict: DoUpdate(
              (old) => ActivitiesCompanion(
                name: Value(a.name),
                sportType: Value(a.sportType),
                startLocal: Value(a.startDateLocal),
                startUtc: Value(a.startDate),
                distance: Value(a.distance > 0 ? a.distance : null),
                movingTime: Value(a.movingTime),
                elapsedTime: Value(a.elapsedTime),
                averageSpeed: Value(a.averageSpeed),
                averageHeartrate: Value(a.averageHeartrate),
                elevationGain: Value(a.totalElevationGain),
                prCount: Value(a.prCount),
                race: Value(a.isRace),
                polyline: Value(a.polyline),
                gearId: Value(a.gearId),
                photoCount: Value(a.totalPhotoCount),
                sufferScore: a.sufferScore == null
                    ? const Value.absent()
                    : Value(a.sufferScore),
                // The list has no calories; keep any fetched from detail.
                calories: a.calories == null
                    ? const Value.absent()
                    : Value(a.calories),
              ),
              target: [_table.source, _table.sourceId],
            ),
          );
        }
      });

  /// The activity copied from [source] under its own ID there, if any.
  Future<Activity?> bySourceId(ActivitySource source, String sourceId) =>
      (_db.select(_table)
            ..where(
              (a) => a.source.equalsValue(source) & a.sourceId.equals(sourceId),
            ))
          .getSingleOrNull();

  /// Removes every activity from [source], e.g. on Strava disconnect.
  Future<void> deleteSource(ActivitySource source) =>
      (_db.delete(_table)..where((a) => a.source.equalsValue(source))).go();

  /// Saves a manual activity: inserts when [id] is null, else updates.
  Future<int> saveManual({
    required String name,
    required String sportType,
    required DateTime startLocal,
    required int movingTime,
    double? distance,
    double? calories,
    double? averageHeartrate,
    bool race = false,
    String? gearId,
    int? id,
  }) async {
    final companion = ActivitiesCompanion(
      source: const Value(ActivitySource.manual),
      name: Value(name),
      sportType: Value(sportType),
      startLocal: Value(startLocal),
      movingTime: Value(movingTime),
      elapsedTime: Value(movingTime),
      distance: Value(distance),
      averageSpeed: Value(
        distance != null && movingTime > 0 ? distance / movingTime : null,
      ),
      calories: Value(calories),
      averageHeartrate: Value(averageHeartrate),
      race: Value(race),
      gearId: Value(gearId),
    );
    if (id == null) return await _db.into(_table).insert(companion);
    await (_db.update(_table)
          ..where(
            (a) =>
                a.id.equals(id) & a.source.equalsValue(ActivitySource.manual),
          ))
        .write(companion);
    return id;
  }

  Future<void> deleteManual(int id) => (_db.delete(_table)
        ..where(
          (a) => a.id.equals(id) & a.source.equalsValue(ActivitySource.manual),
        ))
      .go();
}

final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) => ActivityRepository(ref.watch(appDatabaseProvider)),
);

/// Every activity, newest first.
final activitiesProvider = StreamProvider<List<Activity>>(
  (ref) => ref.watch(activityRepositoryProvider).watchAll(),
);

/// One activity by ID; null when it no longer exists.
final StreamProviderFamily<Activity?, int> activityByIdProvider =
    StreamProvider.family<Activity?, int>(
  (ref, id) => ref.watch(activityRepositoryProvider).watchById(id),
);

/// Health Connect has no activity names: "Morning Run" and the like, as
/// Strava names them.
String _hubName(HubWorkout w) {
  final hour = w.startLocal.hour;
  final part = switch (hour) {
    >= 5 && < 12 => 'Morning',
    >= 12 && < 14 => 'Lunch',
    >= 14 && < 18 => 'Afternoon',
    >= 18 && < 22 => 'Evening',
    _ => 'Night',
  };
  return '$part ${w.sportType}';
}

/// The phone's health hubs: Health Connect (Android), Apple Health (iOS).
const Set<ActivitySource> _hubSources = {
  ActivitySource.healthConnect,
  ActivitySource.appleHealth,
};

/// Shows a workout once when it reached both Strava and a health hub
/// (a watch syncing to both): the Health Connect copy is left out when a
/// Strava activity of the same sport starts within 2 minutes and covers
/// a distance within 5% (decided 16 Nov 2026). Nothing is deleted: the
/// copy is back if Strava is disconnected.
List<Activity> hideDuplicates(List<Activity> all) {
  final strava = [
    for (final a in all)
      if (a.source == ActivitySource.strava) a,
  ];
  if (strava.isEmpty) return all;
  bool duplicate(Activity hub) => strava.any((s) {
        if (sportKindOf(s.sportType) != sportKindOf(hub.sportType)) {
          return false;
        }
        if (s.startLocal.difference(hub.startLocal).inSeconds.abs() > 120) {
          return false;
        }
        final a = s.distance ?? 0;
        final b = hub.distance ?? 0;
        if (a <= 0 || b <= 0) return a <= 0 && b <= 0;
        return (a - b).abs() / math.max(a, b) <= 0.05;
      });
  return [
    for (final a in all)
      if (!_hubSources.contains(a.source) || !duplicate(a)) a,
  ];
}

/// Splits as stored in `activities.splits_json`:
/// {"km": [[metres, seconds, climb], ...], "mi": [...]}.
String encodeSplits({
  required List<StravaSplit> metric,
  required List<StravaSplit> standard,
}) {
  List<List<num>> rows(List<StravaSplit> splits) => [
        for (final s in splits)
          [s.distance, s.movingTime, s.elevationDifference],
      ];
  return jsonEncode({'km': rows(metric), 'mi': rows(standard)});
}

/// The cached thumbnails of an activity; empty if none or not fetched.
List<StravaPhoto> photosOf(Activity activity) {
  final json = activity.photosJson;
  if (json == null) return const [];
  try {
    final data = jsonDecode(json) as Map<String, dynamic>;
    return [
      for (final p in data['photos'] as List? ?? const [])
        StravaPhoto(
          id: (p as Map)['id'] as String,
          url: p['url'] as String,
        ),
    ];
  } on Object {
    return const [];
  }
}
