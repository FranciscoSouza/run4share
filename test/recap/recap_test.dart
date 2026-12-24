import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/activities/strava_sync.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/pro/pro_screen.dart';
import 'package:run4share/features/recap/recap.dart';
import 'package:run4share/features/recap/recap_card.dart';
import 'package:run4share/features/recap/recap_data.dart';
import 'package:run4share/features/recap/recap_scene.dart';
import 'package:run4share/features/recap/recap_screen.dart';
import 'package:run4share/features/recap/recap_share_screen.dart';
import 'package:run4share/features/recap/recap_view.dart';
import 'package:run4share/features/remote/remote_flags.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/share/saved_screen.dart';
import 'package:run4share/features/strava/strava_api.dart';
import 'package:run4share/features/strava/strava_session_store.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/features/video/video_render.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../activities/fake_strava_api.dart';
import '../analytics/fake_analytics.dart';
import '../helpers/pump_app.dart';
import '../photos/photo_flow_test.dart' show settle;
import '../share/fake_share_actions.dart';
import '../strava/fakes.dart' show session;
import '../video/fake_video_exporter.dart';
import 'recap_samples.dart';

class _Flags implements RemoteFlags {
  _Flags() : on = true;

  bool on;
  final _changes = StreamController<void>.broadcast();

  void turn({required bool on}) {
    this.on = on;
    _changes.add(null);
  }

  @override
  bool isOn(RemoteFlag flag) => on;

  @override
  Future<void> refresh() async {}

  @override
  Stream<void> get changes => _changes.stream;
}

class _FailingStrava extends FakeStravaApi {
  _FailingStrava(super.all);

  @override
  Future<Never> activities({
    required int perPage,
    int page = 1,
    DateTime? before,
  }) async =>
      throw const SocketException('offline');
}

void main() {
  setUpAll(initializeDateFormatting);
  final until = DateTime(2026, 12, 24, 10);
  final colour = mapColours.first.photoId;

  group('the days', () {
    RecapSpan span(RecapPeriod p, [DateTime? on]) =>
        RecapSpan.of(p, on ?? until);

    test('count today, and the month and year from their first', () {
      expect(span(RecapPeriod.month).from, DateTime.utc(2026, 12));
      expect(span(RecapPeriod.month).days, 24);
      expect(span(RecapPeriod.days30).from, DateTime.utc(2026, 11, 25));
      for (final p in [
        RecapPeriod.days30,
        RecapPeriod.days60,
        RecapPeriod.days90,
      ]) {
        expect(span(p).days, p.days);
      }
      expect(span(RecapPeriod.year).from, DateTime.utc(2026));
    });

    test('in January the year is the one that ended', () {
      final year = span(RecapPeriod.year, DateTime(2027, 1, 3));
      expect(year.from, DateTime.utc(2026));
      expect(year.to, DateTime.utc(2026, 12, 31));
      expect(year.days, 365);
    });

    test('the month before is whole, also in January', () {
      final s = span(RecapPeriod.lastMonth, DateTime(2027, 1, 3));
      expect(s.from, DateTime.utc(2026, 12));
      expect(s.to, DateTime.utc(2026, 12, 31));
      expect(s.days, 31);
      expect(span(RecapPeriod.lastMonth).days, 30);
    });

    test('are whole: late today is in, late the day before is not', () {
      final s = span(RecapPeriod.days30);
      expect(s.dayOf(DateTime.utc(2026, 12, 24, 23, 59)), 29);
      expect(s.dayOf(DateTime.utc(2026, 11, 25)), 0);
      expect(s.dayOf(DateTime.utc(2026, 11, 24, 23, 59)), isNull);
    });
  });

  group('the recap', () {
    final all = recapSamples(60, until: until);
    final recap = Recap(until: until, photoId: colour);

    test('adds up the workouts of its days and sport', () {
      final data = RecapData.of(recap, all, const RoutePrivacy());
      expect(data.workouts, hasLength(24));
      expect(data.workouts.first.day, 0);
      expect(
        data.metres,
        closeTo(all.take(24).fold<double>(0, (s, a) => s + a.distance!), 0.1),
      );
      expect(recap.withSport(SportKind.ride).workoutsOf(all), isEmpty);
      expect(data.byWeekday.reduce((a, b) => a + b), 24);
      expect(data.onlySport, SportKind.run);
    });

    test('is free for this month, in Calendar, on a colour', () {
      expect(recap.needsPro, isFalse);
      for (final pro in [
        recap.copyWith(period: RecapPeriod.days30),
        recap.copyWith(period: RecapPeriod.year),
        recap.copyWith(style: RecapStyle.bloom),
        recap.copyWith(photoId: 'photo:mine'),
      ]) {
        expect(pro.needsPro, isTrue);
        expect(pro.free.needsPro, isFalse);
      }
    });

    test('is kept as it was, and other settings are not recaps', () {
      final saved = Recap(
        until: until,
        photoId: 'photo:mine',
        period: RecapPeriod.year,
        sport: SportKind.run,
        style: RecapStyle.report,
        align: const Alignment(0.2, -0.4),
        zoom: 2,
        video: false,
      );
      expect(Recap.fromJson(saved.toJson())!.toJson(), saved.toJson());
      expect(Recap.fromJson(const {'mapVideo': true}), isNull);
      expect(Recap.fromJson(const {'recap': true}), isNull);
      expect(MapVideo.fromJson(saved.toJson()), isNull);
    });

    test('hides the ends of every route', () {
      RecapRoute route(RoutePrivacy privacy) => RecapData.of(
            recap,
            all,
            privacy,
          ).workouts.firstWhere((w) => w.route != null).route!;
      final whole = route(const RoutePrivacy());
      final hidden = route(const RoutePrivacy(asked: true, hide: true));
      expect(
        hidden.centred.points.first,
        isNot(whole.centred.points.first),
      );
    });

    test('without distances: by time, and only styles without routes', () {
      final gym = recapSamples(
        10,
        until: until,
        sport: SportKind.workout,
        routes: false,
      );
      final data = RecapData.of(recap, gym, const RoutePrivacy());
      expect(data.byDistance, isFalse);
      expect(
        recap.copyWith(style: RecapStyle.bloom).shownWith(data).style,
        RecapStyle.calendar,
      );
      expect(
        recap.copyWith(style: RecapStyle.report).shownWith(data).style,
        RecapStyle.report,
      );
    });

    test('every style draws any amount, in every language and unit', () async {
      final photo = await _picture();
      for (final locale in AppLocalizations.supportedLocales) {
        for (final workouts in [
          recapSamples(1, until: until),
          recapSamples(300, until: until),
          recapSamples(5, until: until, routes: false),
          recapSamples(3, until: until, sport: SportKind.workout),
        ]) {
          for (final style in RecapStyle.values) {
            for (final period in RecapPeriod.values) {
              final r = recap.copyWith(style: style, period: period);
              final scene = RecapScene(
                RecapData.of(r, workouts, const RoutePrivacy()),
                ActivityFormat(
                  l10n: lookupAppLocalizations(locale),
                  locale: locale.languageCode,
                  units: Units.mi,
                ),
              );
              for (final t in [0.0, 2.0, 5.0, 8.0, 10.0]) {
                final recorder = ui.PictureRecorder();
                scene.paint(
                  Canvas(recorder),
                  const Size(360, 640),
                  t,
                  t == 5 ? r.copyWith(photoId: 'photo:x') : r,
                  photo: t == 5 ? photo : null,
                );
                recorder.endRecording().dispose();
              }
            }
          }
        }
      }
    });
  });

  group('Strava', () {
    late AppDatabase db;
    late FakeStravaApi api;
    late ProviderContainer container;

    void start(FakeStravaApi fake) {
      db = testDatabase();
      addTearDown(db.close);
      api = fake;
      container = ProviderContainer.test(
        overrides: [
          ...baseOverrides(store: MemoryStravaSessionStore(session()), db: db),
          stravaApiProvider.overrideWithValue(api),
          clockProvider.overrideWithValue(() => until),
        ],
      );
    }

    StravaSync sync() => container.read(stravaSyncProvider.notifier);
    Future<int> count() =>
        container.read(activityRepositoryProvider).count(ActivitySource.strava);

    test('is asked once for a period, in large pages', () async {
      start(FakeStravaApi(runs(500, newest: until)));
      await sync().sync();
      api.calls.clear();
      final from = until.subtract(const Duration(days: 90));
      expect(await sync().loadBackTo(from), isTrue);
      expect(api.calls, hasLength(1));
      expect(await count(), greaterThan(90));
      expect(await sync().loadBackTo(from), isTrue);
      expect(api.calls, hasLength(1), reason: 'already on the phone');
      // A year takes what's left of it.
      expect(await sync().loadBackTo(DateTime.utc(2026)), isTrue);
      expect(api.calls, hasLength(2));
      expect(await count(), greaterThan(357));
    });

    test('its first day ever ends it', () async {
      start(FakeStravaApi(runs(40, newest: until)));
      expect(await sync().loadBackTo(DateTime.utc(2026)), isTrue);
      expect(await count(), 40);
      final calls = api.calls.length;
      expect(await sync().loadBackTo(DateTime.utc(2026)), isTrue);
      expect(api.calls, hasLength(calls));
    });

    test("isn't asked for the photos of what a recap loaded", () async {
      start(
        FakeStravaApi([
          for (final a in runs(120, newest: until))
            if (a.id > 30) a.copyWith(totalPhotoCount: 2) else a,
        ]),
      );
      await sync().sync();
      await sync().loadBackTo(DateTime.utc(2026, 9));
      await sync().fetchPhotoLists();
      expect(api.photoCalls, isEmpty);
    });

    test('that fails says so: no total that is too low', () async {
      start(FakeStravaApi(runs(100, newest: until)));
      await sync().sync();
      final kept = db;
      final offline = ProviderContainer.test(
        overrides: [
          ...baseOverrides(
            store: MemoryStravaSessionStore(session()),
            db: kept,
          ),
          stravaApiProvider.overrideWithValue(_FailingStrava(const [])),
        ],
      );
      expect(
        await offline
            .read(stravaSyncProvider.notifier)
            .loadBackTo(DateTime.utc(2026, 9)),
        isFalse,
      );
    });
  });

  group('in the app', () {
    late FakeShareActions share;
    late FakeVideoExporter exporter;
    late FakeAnalytics analytics;
    late _Flags flags;
    late ProviderContainer container;

    Future<void> open(WidgetTester tester) async {
      share = FakeShareActions();
      exporter = FakeVideoExporter();
      analytics = FakeAnalytics();
      flags = _Flags();
      final db = testDatabase();
      final videos = Directory.systemTemp.createTempSync('recap');
      addTearDown(() => videos.deleteSync(recursive: true));
      await tester.runAsync(() async {
        for (final a in recapSamples(40, until: until)) {
          await db.into(db.activities).insert(a);
        }
      });
      await tester.pumpApp(
        overrides: [
          ...baseOverrides(db: db, share: share, analytics: analytics),
          clockProvider.overrideWithValue(() => until),
          remoteFlagsProvider.overrideWithValue(flags),
          videoExporterProvider.overrideWithValue(exporter),
          videoFolderProvider.overrideWithValue(() async => videos),
        ],
      );
      container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      unawaited(
        container.read(routerProvider).push(AppRoutes.create(activityId: 1)),
      );
      await settle(tester);
    }

    Future<void> openRecap(WidgetTester tester) async {
      await tester.ensureVisible(find.byType(RecapCard));
      await tester.pump();
      await tester.tap(find.text('Make my recap'));
      await settle(tester);
      expect(find.byType(RecapScreen), findsOneWidget);
      expect(find.byType(RecapView), findsOneWidget);
    }

    /// Files are written and pictures drawn meanwhile, slowly on a busy
    /// computer.
    Future<void> untilSaved(WidgetTester tester) async {
      for (var i = 0; i < 20; i++) {
        await settle(tester);
        if (find.byType(SavedScreen).evaluate().isNotEmpty) return;
      }
    }

    testWidgets('this month is saved for free, as a video', (tester) async {
      await open(tester);
      await openRecap(tester);
      await tester.tap(find.text('Share'));
      await settle(tester);
      expect(find.byType(RecapShareScreen), findsOneWidget);
      await tester.tap(find.text('Save to Photos'));
      await untilSaved(tester);
      expect(exporter.frames, 300);
      expect(find.byType(SavedScreen), findsOneWidget);
      final creation = (await tester.runAsync(
        () => container.read(creationRepositoryProvider).watchAll().first,
      ))!
          .single;
      expect(creation.activityName, 'My December');
      expect(creation.activityId, isNull);
      expect(
        container.read(creationRepositoryProvider).recapOf(creation)!.period,
        RecapPeriod.month,
      );
      expect(
        analytics.last(AnalyticsEvent.export),
        containsPair('which', 'calendar'),
      );
    });

    testWidgets('an image too', (tester) async {
      await open(tester);
      await openRecap(tester);
      await tester.tap(find.text('Image'));
      await settle(tester);
      await tester.tap(find.text('Share'));
      await settle(tester);
      await tester.tap(find.text('Save to Photos'));
      await untilSaved(tester);
      expect(exporter.frames, 0);
      expect(find.byType(SavedScreen), findsOneWidget);
    });

    testWidgets('a longer period opens Pro, and nothing of it is shown', (
      tester,
    ) async {
      await open(tester);
      await openRecap(tester);
      await tester.tap(find.text('Period'));
      await settle(tester);
      expect(find.text('November'), findsNothing);
      for (final period in ['30 days', '60 days']) {
        await tester.tap(find.text(period));
        await settle(tester);
        expect(find.byType(ProScreen), findsOneWidget);
        expect(container.read(recapProvider)!.period, RecapPeriod.month);
        expect(
          analytics.last(AnalyticsEvent.proGate),
          {'feature': 'recap_period'},
        );
        container.read(routerProvider).pop();
        await settle(tester);
        await tester.pump(const Duration(seconds: 1));
        expect(container.read(recapProvider)!.period, RecapPeriod.month);
      }
    });

    testWidgets('bought there, the period is chosen; with Pro at once', (
      tester,
    ) async {
      await open(tester);
      await openRecap(tester);
      await tester.tap(find.text('Period'));
      await settle(tester);
      await tester.tap(find.text('30 days'));
      await settle(tester);
      await tester.runAsync(
        container.read(proPurchasedProvider.notifier).unlock,
      );
      container.read(routerProvider).pop();
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(container.read(recapProvider)!.period, RecapPeriod.days30);
      await tester.tap(find.text('60 days'));
      await settle(tester);
      expect(find.byType(ProScreen), findsNothing);
      expect(container.read(recapProvider)!.period, RecapPeriod.days60);
    });

    testWidgets('another style can be tried; sharing it is Pro', (
      tester,
    ) async {
      await open(tester);
      await openRecap(tester);
      await tester.tap(find.text('Weeks'));
      await settle(tester);
      await tester.tap(find.text('Share'));
      await settle(tester);
      expect(find.byType(RecapShareScreen), findsNothing);
      await tester.tap(find.text('Use the free style'));
      await settle(tester);
      expect(container.read(recapProvider)!.needsPro, isFalse);
      await tester.tap(find.text('Weeks'));
      await settle(tester);
      await tester.tap(find.text('Share'));
      await settle(tester);
      await tester.tap(find.text('See Pro'));
      await settle(tester);
      expect(find.byType(ProScreen), findsOneWidget);
    });

    testWidgets('Home shows the month and opens it', (tester) async {
      await open(tester);
      container.read(routerProvider).pop();
      await settle(tester);
      // The page before has gone, and takes no more taps.
      await tester.pump(const Duration(seconds: 1));
      final band = find.bySemanticsLabel(RegExp('^Your December, .* km'));
      await tester.showOnHome(band);
      await tester.tap(band);
      await settle(tester);
      expect(find.byType(RecapScreen), findsOneWidget);
      expect(container.read(recapProvider)!.needsPro, isFalse);
      container.read(routerProvider).pop();
      await settle(tester);
      expect(band, findsOneWidget);
      flags.turn(on: false);
      await settle(tester);
      expect(band, findsNothing);
    });

    for (final (now, title, period) in [
      (DateTime(2027, 1, 2, 10), 'December', RecapPeriod.lastMonth),
      (DateTime(2027, 1, 3, 10), 'January', RecapPeriod.month),
    ]) {
      testWidgets('one workout a day: ${now.day} January shows $title', (
        tester,
      ) async {
        final db = testDatabase();
        await tester.runAsync(() async {
          for (final a in recapSamples(40, until: now)) {
            await db.into(db.activities).insert(a);
          }
        });
        await tester.pumpApp(
          overrides: [
            ...baseOverrides(db: db),
            clockProvider.overrideWithValue(() => now),
          ],
        );
        await settle(tester);
        final band = find.bySemanticsLabel(RegExp('^Your $title, .* km'));
        await tester.showOnHome(band);
        await tester.tap(band);
        await settle(tester);
        final c = ProviderScope.containerOf(
          tester.element(find.byType(MaterialApp)),
        );
        expect(c.read(recapProvider)!.period, period);
        expect(c.read(recapProvider)!.needsPro, isFalse);
        await tester.tap(find.text('Period'));
        await settle(tester);
        expect(find.text('January'), findsOneWidget);
        expect(
          find.text('December'),
          period == RecapPeriod.lastMonth ? findsOneWidget : findsNothing,
        );
      });
    }

    testWidgets('no total on Home while older ones may be missing', (
      tester,
    ) async {
      final db = testDatabase();
      await tester.runAsync(() async {
        // All in December, like a first sync of a busy month.
        for (final a in recapSamples(20, until: until)) {
          await db.into(db.activities).insert(a);
        }
      });
      await tester.pumpApp(
        overrides: [
          ...baseOverrides(db: db),
          clockProvider.overrideWithValue(() => until),
        ],
      );
      await settle(tester);
      expect(
        find.bySemanticsLabel(RegExp(r'^Your December\. ')),
        findsOneWidget,
      );
    });

    testWidgets('Home waits for a third workout', (tester) async {
      final db = testDatabase();
      await tester.runAsync(() async {
        // Three, the last one in November.
        for (final a in recapSamples(3, until: until, every: 13)) {
          await db.into(db.activities).insert(a);
        }
      });
      await tester.pumpApp(
        overrides: [
          ...baseOverrides(db: db),
          clockProvider.overrideWithValue(() => until),
        ],
      );
      await settle(tester);
      expect(find.text('Your activities'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Your December')), findsNothing);
    });

    testWidgets('turned off in Firebase, it is gone at once', (tester) async {
      await open(tester);
      expect(find.text('More than one workout'), findsOneWidget);
      flags.turn(on: false);
      await settle(tester);
      expect(find.text('More than one workout'), findsNothing);

      // Someone already on the page.
      flags.turn(on: true);
      await settle(tester);
      await openRecap(tester);
      flags.turn(on: false);
      await settle(tester);
      expect(find.byType(RecapView), findsNothing);
      expect(find.textContaining('short break'), findsOneWidget);
    });
  });
}

Future<ui.Image> _picture() {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 40, 60),
    Paint()..color = const Color(0xFF336699),
  );
  return recorder.endRecording().toImage(40, 60);
}
