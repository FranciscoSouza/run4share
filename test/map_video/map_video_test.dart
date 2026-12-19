import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/route_background_screen.dart';
import 'package:run4share/features/map_video/map_scene.dart';
import 'package:run4share/features/map_video/map_share_screen.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_video_screen.dart';
import 'package:run4share/features/map_video/map_workout.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/pro/pro_screen.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/share/saved_screen.dart';
import 'package:run4share/features/stickers/activity_streams.dart';
import 'package:run4share/features/stickers/polyline.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/features/video/video_render.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../analytics/fake_analytics.dart';
import '../helpers/pump_app.dart';
import '../photos/fake_photo_library.dart';
import '../photos/photo_flow_test.dart' show settle;
import '../photos/strava_photos_test.dart' show withPhotos;
import '../share/fake_share_actions.dart';
import '../video/fake_video_exporter.dart';

void main() {
  setUpAll(initializeDateFormatting);

  final run = sampleActivityFor(SportKind.run, name: 'Morning Run');

  MapWorkout workout(
    Activity activity, {
    RoutePrivacy privacy = const RoutePrivacy(),
    Units units = Units.km,
  }) =>
      MapWorkout.of(activity, privacy: privacy, units: units)!;

  group('the figures', () {
    test('start at nothing and end at the totals', () {
      final w = workout(run);
      final start = w.at(0);
      expect((start.distance, start.climb), (0, 0));
      expect(start.seconds, lessThan(60));
      final end = w.at(1);
      expect(end.distance, 10020);
      expect(end.seconds, 2816);
      expect(end.speed, closeTo(10020 / 2816, 1e-9));
      expect(end.heartRate, 152);
      expect(end.climb, 48);
    });

    test('only ever go up, and follow the recording', () {
      final w = workout(run);
      var before = w.at(0);
      final speeds = <double>{};
      for (var i = 1; i <= 100; i++) {
        final now = w.at(i / 100);
        expect(now.seconds, greaterThanOrEqualTo(before.seconds));
        expect(now.climb, greaterThanOrEqualTo(before.climb));
        expect(now.heartRate, inInclusiveRange(90, 200));
        speeds.add(now.speed);
        before = now;
      }
      expect(speeds.length, greaterThan(50), reason: 'the pace moves');
    });

    test('a pause takes no time and stops nothing', () {
      // Half way, then 40 slices standing still, then the rest.
      final streams = ActivityStreams(
        duration: 1200,
        distance: [
          for (var i = 0; i < 80; i++) (i + 1) * 12.5,
          for (var i = 0; i < 40; i++) 1000,
          for (var i = 0; i < 80; i++) 1000 + (i + 1) * 12.5,
        ],
        moving: [for (var i = 0; i < 200; i++) i < 80 || i >= 120],
      );
      final w = workout(
        run.copyWith(
          distance: const Value(2000),
          movingTime: 960,
          streamsJson: Value(streams.toJson()),
        ),
      );
      expect(w.at(0.25).seconds, closeTo(240, 1));
      expect(w.at(0.75).seconds, closeTo(720, 10));
    });

    test('without recordings they rise evenly', () {
      final w = workout(run.copyWith(streamsJson: const Value(null)));
      final half = w.at(0.5);
      expect(half.seconds, 1408);
      expect(half.speed, closeTo(10020 / 2816, 1e-9));
      expect(half.heartRate, 152);
    });

    test('too many splits are joined, a short last one is left out', () {
      String json(int count, {double last = 1000}) => jsonEncode({
            'km': [
              for (var i = 0; i < count; i++)
                [if (i == count - 1) last else 1000, 300, 0],
            ],
          });
      List<MapSplit> splits(String json) =>
          workout(run.copyWith(splitsJson: Value(json))).splits;
      expect(splits(json(11, last: 20)), hasLength(10));
      // The last one alone is less than half a bar of three.
      expect(splits(json(100)), hasLength(33));
      expect(splits(json(100)).first.secondsPerUnit, 300);
      expect(splits(json(1)), isEmpty);
      expect(splits('?'), isEmpty);
    });
  });

  group('hidden ends', () {
    const hide = RoutePrivacy(hide: true, asked: true, angle: 1);

    test('no point near the start or finish is drawn, nor a start mark', () {
      final whole = workout(run);
      final hidden = workout(run, privacy: hide);
      expect(whole.wholeRoute, isTrue);
      expect(hidden.wholeRoute, isFalse);
      // Cut open: its ends no longer meet.
      expect(
        (hidden.points.first - hidden.points.last).distance,
        greaterThan(0.1),
      );
      // The figures stay the same.
      expect(hidden.at(1).distance, whole.at(1).distance);
    });

    test('nothing left: no map video', () {
      final short = run.copyWith(
        polyline: Value(encodePolyline([(51.5, 0), (51.501, 0)])),
      );
      expect(
        MapWorkout.of(short, privacy: hide, units: Units.km),
        isNull,
      );
      expect(
        MapWorkout.of(
          run.copyWith(polyline: const Value(null)),
          privacy: const RoutePrivacy(),
          units: Units.km,
        ),
        isNull,
      );
    });
  });

  test('a photo is moved by the finger and never past its edge', () {
    const landscape = Size(1600, 900);
    const box = Size(90, 160);
    // 284 wide at the box's height: 194 hidden.
    final moved =
        dragged(Alignment.center, const Offset(-10, 5), box, landscape);
    expect(moved.x, closeTo(20 / 194.4, 1e-2));
    expect(moved.y, 0);
    expect(
      dragged(Alignment.center, const Offset(900, 0), box, landscape).x,
      -1,
    );
    expect(alignedCrop(landscape, Alignment.centerRight).right, 1);
  });

  test('a pinch shows less of the photo, never past its edge', () {
    const portrait = Size(900, 1600);
    final whole = alignedCrop(portrait, Alignment.center);
    final twice = alignedCrop(portrait, Alignment.center, zoom: 2);
    expect(twice.width, closeTo(whole.width / 2, 1e-9));
    expect(twice.height, closeTo(whole.height / 2, 1e-9));
    expect(twice.center.dx, closeTo(0.5, 1e-9));
    // Zoomed in, a 9:16 photo can be moved, and stops at its top.
    const box = Size(90, 160);
    final up =
        dragged(Alignment.center, const Offset(0, 900), box, portrait, zoom: 2);
    expect(up.y, -1);
    expect(alignedCrop(portrait, up, zoom: 2).top, 0);
    expect(clampZoom(9), maxZoom);
    expect(clampZoom(0.4), 1);
  });

  test('free is the side map on a colour', () {
    final free = MapVideo(activityId: 1, photoId: mapColours[2].photoId);
    expect(free.needsPro, isFalse);
    expect(free.copyWith(layout: MapLayout.big).needsPro, isTrue);
    expect(free.copyWith(photoId: 'photo:a').needsPro, isTrue);
    expect(free.copyWith(photoId: 'template:good-dog').needsPro, isTrue);
  });

  test('its settings survive being saved', () {
    const video = MapVideo(
      activityId: 7,
      photoId: 'photo:a',
      align: Alignment(0.5, -1),
      zoom: 2.5,
      layout: MapLayout.big,
      chosen: {MapStat.time, MapStat.climb},
      seconds: 15,
    );
    final back = MapVideo.fromJson(
      jsonDecode(jsonEncode(video.toJson())) as Map<String, Object?>,
    )!;
    expect(back.toJson(), video.toJson());
    expect(MapVideo.fromJson(const {'activityId': 7}), isNull);
  });

  test('draws at every moment, language, unit and layout', () {
    for (final locale in AppLocalizations.supportedLocales) {
      for (final units in Units.values) {
        final format = ActivityFormat(
          l10n: lookupAppLocalizations(locale),
          locale: locale.toString(),
          units: units,
        );
        for (final sport in [SportKind.run, SportKind.ride, SportKind.hike]) {
          final full = sampleActivityFor(sport, name: 'A' * 60);
          final bare = full.copyWith(
            averageHeartrate: const Value(null),
            elevationGain: const Value(null),
            splitsJson: const Value(null),
            streamsJson: const Value(null),
          );
          for (final activity in [full, bare]) {
            final scene = MapScene.of(activity, format, const RoutePrivacy())!;
            for (final layout in MapLayout.values) {
              for (final stats in [MapStat.values.toSet(), <MapStat>{}]) {
                for (final t in [0.0, 0.5, 4.0, 10.0]) {
                  final recorder = ui.PictureRecorder();
                  scene.paint(
                    Canvas(recorder),
                    const Size(90, 160),
                    t,
                    MapVideo(
                      activityId: 1,
                      photoId: mapColours.first.photoId,
                      layout: layout,
                      chosen: stats,
                    ),
                  );
                  recorder.endRecording().dispose();
                }
              }
            }
          }
        }
      }
    }
  });

  group('the screens', () {
    late AppDatabase db;
    late FakeVideoExporter exporter;
    late FakeShareActions share;
    late FakeAnalytics analytics;
    late FakePhotoLibrary photos;
    late int id;

    Future<ProviderContainer> pump(
      WidgetTester tester, {
      RoutePrivacy privacy = const RoutePrivacy(asked: true),
    }) async {
      db = testDatabase();
      exporter = FakeVideoExporter();
      share = FakeShareActions();
      analytics = FakeAnalytics();
      photos = FakePhotoLibrary();
      final folder = Directory.systemTemp.createTempSync('videos');
      await tester.runAsync(() async {
        final repo = ActivityRepository(db);
        await repo.upsertStrava(withPhotos(1));
        id = (await repo.watchAll().first).single.id;
      });
      await tester.pumpApp(
        overrides: [
          ...baseOverrides(
            db: db,
            share: share,
            analytics: analytics,
            routePrivacy: privacy,
          ),
          photoLibraryProvider.overrideWithValue(photos),
          videoExporterProvider.overrideWithValue(exporter),
          videoFolderProvider.overrideWithValue(() async => folder),
        ],
      );
      return ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
    }

    Future<void> background(WidgetTester tester, ProviderContainer c) async {
      c.read(routerProvider).push(AppRoutes.routeBackground(id)).ignore();
      await settle(tester);
      expect(find.byType(RouteBackgroundScreen), findsOneWidget);
    }

    testWidgets('on a colour it is free, saved, kept and edited again', (
      tester,
    ) async {
      final c = await pump(tester);
      await background(tester, c);
      await tester.tap(find.bySemanticsLabel('Background 2'));
      await tester.tap(find.text('Next'));
      await settle(tester);
      expect(find.byType(MapVideoScreen), findsOneWidget);
      await tester.tap(find.text('15 s'));
      await tester.tap(find.text('Time'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share'));
      await settle(tester);
      expect(find.byType(MapShareScreen), findsOneWidget);

      await tester.tap(find.text('Save to Photos'));
      await settle(tester, rounds: 30);
      expect(exporter.frames, 450);
      expect(share.savedVideos, hasLength(1));
      expect(find.byType(SavedScreen), findsOneWidget);
      final event = analytics.last(AnalyticsEvent.export);
      expect(event['mode'], 'map_video');
      expect(event['from'], 'map_colour');

      final creations = c.read(creationRepositoryProvider);
      final made = await tester.runAsync(
        () async => (await creations.watchAll().first).single,
      );
      final saved = creations.mapVideoOf(made!)!;
      expect(saved.photoId, mapColours[1].photoId);
      expect(saved.stats, isNot(contains(MapStat.time)));
      expect(creations.settingsOf(made), isNull);

      c.read(mapVideoProvider.notifier).video = null;
      c.read(routerProvider).go(AppRoutes.creations);
      await settle(tester);
      c.read(routerProvider).push(AppRoutes.creation(made.id)).ignore();
      await settle(tester);
      await tester.tap(find.text('Edit'));
      await settle(tester);
      expect(find.byType(MapVideoScreen), findsOneWidget);
      expect(c.read(mapVideoProvider)!.seconds, 15);
    });

    Future<void> openShare(WidgetTester tester, ProviderContainer c) async {
      c.read(mapVideoProvider.notifier).video =
          MapVideo(activityId: id, photoId: mapColours.first.photoId);
      c.read(routerProvider).push(AppRoutes.mapVideoShare).ignore();
      await settle(tester);
      expect(find.byType(MapShareScreen), findsOneWidget);
    }

    testWidgets('a Strava activity: Add to Strava saves and opens it', (
      tester,
    ) async {
      final c = await pump(tester);
      await openShare(tester, c);
      await tester.tap(find.bySemanticsLabel('Add to Strava'));
      await settle(tester, rounds: 30);
      expect(share.savedVideos, hasLength(1));
      expect(find.text('Add it to your Strava activity'), findsOneWidget);
      await tester.tap(find.text('Open in Strava'));
      await settle(tester);
      expect(share.openedStrava, ['1']);
      expect(find.byType(MapShareScreen), findsOneWidget);
    });

    testWidgets('not from Strava: no Add to Strava', (tester) async {
      final c = await pump(tester);
      await tester.runAsync(
        () => (db.update(db.activities)..where((a) => a.id.equals(id))).write(
          const ActivitiesCompanion(
            source: Value(ActivitySource.appleHealth),
          ),
        ),
      );
      await openShare(tester, c);
      expect(find.text('Save to Photos'), findsOneWidget);
      expect(find.text('Add to Strava'), findsNothing);
    });

    testWidgets('a photo can be tried; sharing it asks for Pro', (
      tester,
    ) async {
      final c = await pump(tester);
      await background(tester, c);
      await tester.tap(find.text('My photo'));
      await settle(tester);
      expect(photos.picks, 1);
      expect(find.text('Drag to move it, pinch to zoom.'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await settle(tester);
      await tester.tap(find.text('Big map'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(find.text('Pro on this map video'), findsOneWidget);
      await tester.tap(find.text('See Pro'));
      await tester.pumpAndSettle();
      expect(find.byType(ProScreen), findsOneWidget);
      c.read(routerProvider).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use the free style'));
      await tester.pumpAndSettle();
      expect(c.read(mapVideoProvider)!.needsPro, isFalse);
      expect(find.byType(MapVideoScreen), findsOneWidget);
      await tester.tap(find.text('Share'));
      await settle(tester);
      expect(find.byType(MapShareScreen), findsOneWidget);
    });

    testWidgets('the privacy switch is the one in Settings', (tester) async {
      final c = await pump(tester);
      await background(tester, c);
      await tester.tap(find.text('Next'));
      await settle(tester);
      await tester.tap(find.byType(Switch));
      await settle(tester);
      expect(c.read(routePrivacyProvider).hide, isTrue);
    });

    testWidgets("from What's new: choose whose route", (tester) async {
      final c = await pump(tester);
      c.read(routerProvider).push(AppRoutes.mapVideoActivity).ignore();
      await settle(tester, rounds: 20);
      await tester.tap(find.text('Run 1'));
      await settle(tester);
      expect(find.byType(RouteBackgroundScreen), findsOneWidget);
    });
  });
}
