import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/create_screen.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/creations/creation_detail_screen.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/pro/pro_screen.dart';
import 'package:run4share/features/share/saved_screen.dart';
import 'package:run4share/features/stickers/data_sticker_views.dart';
import 'package:run4share/features/stickers/sticker_facts.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/video/clip_view.dart';
import 'package:run4share/features/video/overlay_image.dart';
import 'package:run4share/features/video/own_video.dart';
import 'package:run4share/features/video/own_video_finish_screen.dart';
import 'package:run4share/features/video/own_video_moment_screen.dart';
import 'package:run4share/features/video/own_video_stats_screen.dart';
import 'package:run4share/features/video/stat_sticker.dart';
import 'package:run4share/features/video/trim_strip.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/features/video/video_motion.dart';
import 'package:run4share/features/video/video_render.dart';

import '../analytics/fake_analytics.dart';
import '../helpers/pump_app.dart';
import '../photos/fake_photo_library.dart';
import '../photos/photo_flow_test.dart' show settle;
import '../share/fake_share_actions.dart';
import 'fake_video_exporter.dart';

Duration s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

void main() {
  group('trimming', () {
    (Duration, Duration) move(TrimPart part, num start, num end, num by) =>
        moveTrim(
          part: part,
          start: s(start),
          end: s(end),
          by: s(by),
          from: Duration.zero,
          to: s(40),
          shortest: minVideoLength,
        );

    test('keeps between 1 and 15 seconds, inside the clip', () {
      expect(move(TrimPart.start, 10, 20, 3), (s(13), s(20)));
      expect(move(TrimPart.start, 10, 20, 30), (s(19), s(20)));
      expect(move(TrimPart.start, 10, 20, -9), (s(5), s(20)));
      expect(move(TrimPart.end, 10, 20, 30), (s(10), s(25)));
      expect(move(TrimPart.end, 30, 38, 30), (s(30), s(40)));
      expect(move(TrimPart.end, 10, 20, -30), (s(10), s(11)));
    });

    test('moving the middle keeps the length', () {
      expect(move(TrimPart.both, 10, 20, 5), (s(15), s(25)));
      expect(move(TrimPart.both, 10, 20, 50), (s(30), s(40)));
      expect(move(TrimPart.both, 10, 20, -50), (s(0), s(10)));
    });
  });

  group('the clip', () {
    late FakeVideoExporter exporter;
    late ProviderContainer container;

    setUp(() {
      exporter = FakeVideoExporter();
      container = ProviderContainer(
        overrides: [videoExporterProvider.overrideWithValue(exporter)],
      );
      addTearDown(container.dispose);
    });

    OwnVideo video() => container.read(ownVideoProvider)!;
    OwnVideoNotifier notifier() => container.read(ownVideoProvider.notifier);

    test('starts with the first 15 seconds and the middle', () async {
      await notifier().open(1, 'a.mov');
      expect((video().start, video().end), (Duration.zero, maxVideoLength));
      expect(video().crop.center.dx, closeTo(0.5, 1e-9));
      expect(video().crop.height, 1);
    });

    test('a crop stays inside the clip and keeps its shape', () async {
      await notifier().open(1, 'a.mov');
      notifier().crop(const Offset(2, -1), 2);
      final crop = video().crop;
      expect(crop.right, closeTo(1, 1e-9));
      expect(crop.top, 0);
      expect(crop.width * 1920 / (crop.height * 1080), closeTo(9 / 16, 1e-9));
      expect(notifier().zoom, closeTo(2, 1e-9));
    });

    test('figures fill the rows; another shape places them again', () async {
      await notifier().open(1, 'a.mov');
      notifier()
        ..addFirst({VideoStat.distance, VideoStat.time, VideoStat.route})
        ..setColour(VideoStat.time, StickerColour.red)
        ..toggle(VideoStat.distance)
        ..toggle(VideoStat.climb);
      VideoSticker of(VideoStat stat) =>
          video().stickers!.firstWhere((x) => x.stat == stat);
      // The climb takes the row the distance left.
      expect(
        of(VideoStat.climb).placement.center.dy,
        lessThan(of(VideoStat.time).placement.center.dy),
      );
      notifier().setFormat(ShareFormat.square);
      expect(of(VideoStat.time).colour, StickerColour.red);
      final rows = [
        for (final stat in [VideoStat.time, VideoStat.climb])
          of(stat).placement.center.dy * 1080,
      ];
      expect((rows[0] - rows[1]).abs(), closeTo(180, 0.01));
    });

    test('another clip keeps the stickers and deletes the old copy', () async {
      final dir = Directory.systemTemp.createTempSync('clips');
      addTearDown(() => dir.deleteSync(recursive: true));
      final old = File('${dir.path}/a.mov')..writeAsBytesSync([1]);
      await notifier().open(1, old.path);
      notifier().addFirst({VideoStat.time});
      await notifier().open(1, '${dir.path}/b.mov');
      expect(video().stickers, hasLength(1));
      expect(old.existsSync(), isFalse);
      // Another activity starts afresh.
      await notifier().open(2, '${dir.path}/c.mov');
      expect(video().stickers, isNull);
    });
  });

  test('every figure and chart gets a place of its own', () {
    for (final format in ShareFormat.values) {
      final placed = <VideoSticker>[];
      for (final stat in VideoStat.values) {
        // Two charts fill a square picture.
        if (format == ShareFormat.square && stat == VideoStat.elevationChart) {
          continue;
        }
        final at = firstPlacement(stat, format, placed);
        expect(
          placed.where((p) => p.placement.center == at.center),
          isEmpty,
          reason: '$stat in $format',
        );
        expect(at.center.dy, inInclusiveRange(0.05, 0.95));
        placed.add(VideoSticker(stat: stat, placement: at));
      }
    }
  });

  test('a picked file is a video by what the picker says, else its ending', () {
    expect(isClip(XFile('/tmp/IMG_1.MOV')), isTrue);
    expect(isClip(XFile('/tmp/1.jpg')), isFalse);
    expect(isClip(XFile('/tmp/1', mimeType: 'video/mp4')), isTrue);
  });

  group('motion', () {
    test('counts up, then the others; nothing before its time', () {
      final t = MotionTiming(VideoMotion.countUp, s(1), s(15));
      expect(t.at(s(0.99)), hiddenLook);
      expect(t.at(s(1)), (count: 0, others: 0, all: 1));
      expect(t.at(s(1.5)).count, inExclusiveRange(0.4, 0.8));
      expect(t.at(s(2.3)).others, 0);
      expect(t.at(s(2.8)).others, inExclusiveRange(0.4, 0.8));
      expect(t.at(s(3)), finishedLook);
      final fade = MotionTiming(VideoMotion.fadeIn, s(1), s(15));
      expect(fade.at(s(1.45)).all, closeTo(0.5, 0.01));
      expect(
        MotionTiming(VideoMotion.still, s(3), s(15)).at(s(0)),
        finishedLook,
      );
    });

    test('always ends inside the clip', () {
      expect(MotionTiming(VideoMotion.countUp, s(14), s(15)).from, s(12));
      for (final clip in [1, 2, 3.5, 8]) {
        for (final motion in VideoMotion.values) {
          final t = MotionTiming(motion, s(9), s(clip));
          expect(t.end, lessThan(s(clip)), reason: '$motion in $clip s');
        }
      }
    });

    test('a picture for each frame that changes', () {
      const video = OwnVideo(
        activityId: 1,
        path: 'a.mov',
        info: VideoInfo(
          width: 1080,
          height: 1920,
          duration: Duration(seconds: 20),
        ),
        start: Duration(seconds: 3),
        end: Duration(seconds: 8),
        crop: Rect.fromLTWH(0, 0, 1, 1),
        appear: Duration(seconds: 2),
      );
      expect(overlayMoments(video).single.from, Duration.zero);
      final count = overlayMoments(video.copyWith(motion: VideoMotion.countUp));
      expect(count, hasLength(62));
      expect((count.first.from, count.first.look.count), (s(2), 0));
      expect(count.last.look, finishedLook);
    });
  });

  group('flow', () {
    late FakeVideoExporter exporter;
    late FakeShareActions share;
    late FakeAnalytics analytics;
    late FakePhotoLibrary photos;
    late AppDatabase db;
    String? picked;
    final clips = <VideoClip>[];

    Future<void> launch(WidgetTester tester, {bool pro = false}) async {
      exporter = FakeVideoExporter();
      share = FakeShareActions();
      analytics = FakeAnalytics();
      photos = FakePhotoLibrary();
      picked = 'clip.mov';
      final folder = Directory.systemTemp.createTempSync('videos');
      final creations = Directory.systemTemp.createTempSync('creations');
      addTearDown(() {
        for (final dir in [folder, creations]) {
          if (dir.existsSync()) dir.deleteSync(recursive: true);
        }
      });
      db = testDatabase();
      final sample = sampleActivityFor(SportKind.run, name: 'Morning Run');
      await tester.runAsync(
        () => db.into(db.activities).insert(sample.copyWith(id: 7)),
      );
      await tester.pumpApp(
        overrides: [
          ...baseOverrides(
            db: db,
            share: share,
            analytics: analytics,
            folder: creations,
            onClip: clips.add,
          ),
          newItemCatalogueProvider.overrideWithValue(const {}),
          proAtLaunchProvider.overrideWithValue(pro),
          videoExporterProvider.overrideWithValue(exporter),
          videoFolderProvider.overrideWithValue(() async => folder),
          pickVideoProvider.overrideWithValue(() async => picked),
          photoLibraryProvider.overrideWithValue(photos),
        ],
      );
      await settle(tester);
    }

    Future<void> toMoment(WidgetTester tester) async {
      photos.next = picked == null ? null : 'clip:$picked';
      await tester.tap(find.text('Create'));
      await settle(tester);
      await tester.tap(find.text('Your photo or video'));
      await settle(tester);
    }

    /// Drawing the stickers and writing files need real time.
    Future<void> tapAndWait(
      WidgetTester tester,
      String label, {
      int rounds = 30,
    }) async {
      await tester.runAsync(() async {
        await tester.tap(find.text(label));
        for (var i = 0; i < rounds; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 30));
          await tester.pump(const Duration(milliseconds: 50));
        }
      });
      await settle(tester);
    }

    ProviderContainer container(WidgetTester tester) =>
        ProviderScope.containerOf(
          tester.element(find.byType(StoryCanvas).last),
        );

    testWidgets('from Create to a saved video, kept in My Creations', (
      tester,
    ) async {
      await launch(tester);
      await toMoment(tester);
      expect(find.byType(OwnVideoMomentScreen), findsOneWidget);
      expect(find.text('0:00 to 0:15'), findsOneWidget);
      expect(find.text('15 seconds'), findsOneWidget);

      // The window moves a quarter of the 40-second strip.
      final strip = tester.getRect(find.byType(TrimStrip));
      await tester.timedDragFrom(
        strip.centerLeft + Offset(strip.width * 15 / 80, 0),
        Offset(strip.width / 4, 0),
        const Duration(milliseconds: 300),
      );
      await settle(tester);
      expect(find.text('15 seconds'), findsOneWidget);
      expect(find.text('0:00 to 0:15'), findsNothing);
      await tester.tap(find.byTooltip('Sound on'));
      await tester.tap(find.text('4:5'));
      await settle(tester);
      await tester.tap(find.text('Next'));
      await settle(tester);

      expect(find.byType(OwnVideoStatsScreen), findsOneWidget);
      expect(find.text('KILOMETRES'), findsOneWidget);
      expect(find.text('10.02'), findsOneWidget);
      // Off and on again.
      await tester.tap(find.text('Distance'));
      await settle(tester);
      expect(find.text('10.02'), findsNothing);
      await tester.tap(find.text('Distance'));
      await settle(tester);
      expect(find.text('10.02'), findsOneWidget);

      await tapAndWait(tester, 'Share');
      expect(find.byType(OwnVideoFinishScreen), findsOneWidget);
      final job = exporter.jobs.single;
      expect((job.width, job.height), (1080, 1350));
      expect(job.sound, isFalse);
      expect(job.start, greaterThan(s(8)));
      expect(job.end - job.start, s(15));
      final overlay =
          img.decodePng(File(job.overlays.single.path).readAsBytesSync())!;
      expect((overlay.width, overlay.height), (1080, 1350));
      expect(overlay.getPixel(540, 700).a, 0);
      expect(overlay.any((p) => p.a == 255), isTrue);

      expect(find.text('Ready: 15 seconds'), findsOneWidget);
      await tapAndWait(tester, 'Save to Photos');
      expect(share.savedVideos, [job.output]);
      expect(find.byType(SavedScreen), findsOneWidget);
      expect(find.text('Saved to Photos'), findsOneWidget);
      tester.element(find.byType(SavedScreen)).pop();
      await settle(tester);
      await tapAndWait(tester, 'Instagram Stories');
      expect(share.copiedTexts, ['#run4share']);
      expect(share.shared, [job.output]);

      // Kept once, with its still, however often it's shared.
      final kept = await tester.runAsync(() => db.select(db.creations).get());
      expect(kept, hasLength(1));
      expect(kept!.single.isVideo, isTrue);
      expect(kept.single.activityName, 'Morning Run');
      expect(analytics.last(AnalyticsEvent.export)['mode'], 'own_video');
    });

    testWidgets('whole-workout stats only, and all the activity has', (
      tester,
    ) async {
      await launch(tester, pro: true);
      await toMoment(tester);
      await tester.tap(find.text('Next'));
      await settle(tester);
      expect(find.byType(OwnVideoStatsScreen), findsOneWidget);
      expect(find.text('Whole workout'), findsNothing);
      expect(find.text('Live in the clip'), findsNothing);
      final facts = container(tester).read(stickerFactsProvider(7))!;
      for (final name in ['Max HR', 'Best pace', 'Pace chart']) {
        await tester.tap(find.text(name));
        await settle(tester);
      }
      expect(find.text('MAX HR'), findsOneWidget);
      expect(
        find.text('${facts.charts.heartRate!.max.round()}'),
        findsOneWidget,
      );
      expect(find.text('BEST PACE /KM'), findsOneWidget);
      expect(find.byType(PaceSticker), findsOneWidget);
      // Manual entries only: this run has no shoe.
      expect(find.text('Shoe'), findsNothing);
    });

    /// The clip plays at [at], as its player would say.
    Future<void> playAt(WidgetTester tester, num at) async {
      clips.last.onPosition!(s(at));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('motion: tried, shown, and made with Pro', (tester) async {
      await launch(tester, pro: true);
      await toMoment(tester);
      await tester.tap(find.text('Next'));
      await settle(tester);
      await tester.tap(find.text('Motion'));
      await settle(tester);
      expect(find.textContaining('Stats appear'), findsNothing);
      await tester.tap(find.text('Count up'));
      await settle(tester);
      expect(find.text('Stats appear at 0:01'), findsOneWidget);
      expect(find.text('0.00'), findsOneWidget);
      await playAt(tester, 1.6);
      expect(find.text('0.00'), findsNothing);
      expect(find.text('10.02'), findsNothing);
      await playAt(tester, 5);
      expect(find.text('10.02'), findsOneWidget);

      final bar = tester.getRect(
        find
            .ancestor(
              of: find.text('Stats appear at 0:01'),
              matching: find.byType(GestureDetector),
            )
            .first,
      );
      await tester.tapAt(bar.centerLeft + Offset(bar.width * 4 / 15, 0));
      await settle(tester);
      expect(find.text('Stats appear at 0:04'), findsOneWidget);
      await tester.tap(find.text('Behind bright areas'));
      await settle(tester);
      expect(analytics.last(AnalyticsEvent.videoMotion), {
        'what': 'clouds',
        'value': 'on',
      });
      await tester.tap(find.byTooltip('Close'));
      await settle(tester);
      expect(find.text('Count up'), findsOneWidget);

      await tapAndWait(tester, 'Share', rounds: 400);
      final job = exporter.jobs.single;
      expect(job.overlays, hasLength(62));
      expect(job.overlays.first.from, s(4));
      expect((job.fade, job.behindClouds), (Duration.zero, true));
      await tapAndWait(tester, 'Save to Photos');
      expect(exporter.stillsAt, s(6));
    });

    testWidgets('without Pro: motion can be tried; sharing asks for Pro', (
      tester,
    ) async {
      await launch(tester);
      await toMoment(tester);
      await tester.tap(find.text('Next'));
      await settle(tester);
      await tester.tap(find.text('Motion'));
      await settle(tester);
      await tester.tap(find.text('Fade in'));
      await settle(tester);
      await tester.tap(find.text('Share'));
      await settle(tester);
      expect(find.text('Motion is Pro'), findsOneWidget);
      expect(analytics.last(AnalyticsEvent.proGate)['feature'], 'video:motion');
      await tester.tap(find.text('Without motion'));
      await settle(tester);
      expect(find.byType(OwnVideoFinishScreen), findsNothing);
      await tapAndWait(tester, 'Share');
      expect(exporter.jobs.single.overlays, hasLength(1));
      expect(exporter.jobs.single.fade, Duration.zero);
    });

    testWidgets('a surface: tried, then plain stickers or Pro', (
      tester,
    ) async {
      await launch(tester);
      await toMoment(tester);
      await tester.tap(find.text('Next'));
      await settle(tester);
      OwnVideo video() => container(tester).read(ownVideoProvider)!;
      await tester.tap(find.byType(StatSticker).first);
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Surface'));
      await settle(tester);
      await tester.tap(find.text('Painted'));
      await settle(tester);
      expect(
        video().stickers!.first.placement.surface.look,
        SurfaceLook.painted,
      );
      expect(video().stickers![1].placement.surface, StickerSurface.flat);
      expect(analytics.last(AnalyticsEvent.stickerStyle)['value'], 'painted');

      await tester.tap(find.text('Share'));
      await settle(tester);
      expect(find.text('Surface is Pro'), findsOneWidget);
      await tester.tap(find.text('Plain stickers'));
      await settle(tester);
      expect(video().onSurface, isFalse);
      await tapAndWait(tester, 'Share');
      expect(exporter.jobs, hasLength(1));
    });

    testWidgets('a chart needs Pro', (tester) async {
      await launch(tester);
      await toMoment(tester);
      await tester.tap(find.text('Next'));
      await settle(tester);
      await tester.tap(find.text('HR chart'));
      await settle(tester);
      expect(find.byType(ProScreen), findsOneWidget);
      expect(
        analytics.last(AnalyticsEvent.proGate)['feature'],
        'video:heartChart',
      );
    });

    testWidgets('a failed export can be tried again; another video', (
      tester,
    ) async {
      await launch(tester);
      await toMoment(tester);
      await tester.tap(find.text('Next'));
      await settle(tester);
      exporter.fail = const VideoException(VideoFailure.failed);
      await tapAndWait(tester, 'Share');
      expect(find.textContaining("Couldn't make the video"), findsOneWidget);
      exporter.fail = null;
      await tapAndWait(tester, 'Try again');
      expect(find.text('Ready: 15 seconds, with sound'), findsOneWidget);

      picked = 'other.mov';
      await tester.tap(find.text('Use another video'));
      await settle(tester, rounds: 40);
      expect(find.byType(OwnVideoMomentScreen), findsOneWidget);
      expect(find.byType(OwnVideoStatsScreen), findsNothing);
      expect(find.byKey(const ValueKey('other.mov')), findsOneWidget);
    });

    testWidgets('backing out, and a clip that can not be opened', (
      tester,
    ) async {
      await launch(tester);
      picked = null;
      await toMoment(tester);
      expect(find.byType(OwnVideoMomentScreen), findsNothing);
      expect(find.byType(CreateScreen), findsOneWidget);
      photos.next = 'clip:broken.mov';
      exporter.clip = null;
      await tester.tap(find.text('Your photo or video'));
      await settle(tester);
      expect(find.textContaining("can't be opened"), findsOneWidget);
      expect(find.byType(OwnVideoMomentScreen), findsNothing);
    });

    testWidgets('an activity offers photos and videos; a video goes on', (
      tester,
    ) async {
      await launch(tester);
      photos.next = 'clip:/tmp/mine.mov';
      await tester.showOnHome(find.text('Morning Run'));
      await tester.tap(find.text('Morning Run'));
      await settle(tester);
      await tester.tap(find.text('Your photo or video'));
      await settle(tester);
      expect(photos.offeredVideos, isTrue);
      expect(find.byType(OwnVideoMomentScreen), findsOneWidget);
      await tester.tap(find.text('Next'));
      await settle(tester);
      expect(container(tester).read(ownVideoProvider)!.path, '/tmp/mine.mov');
    });

    testWidgets('a kept video plays and has no Edit; deleting takes both', (
      tester,
    ) async {
      await launch(tester);
      final repo = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      ).read(creationRepositoryProvider);
      late File file;
      late File still;
      await tester.runAsync(() async {
        final source = File(
          '${Directory.systemTemp.createTempSync('made').path}/v.mp4',
        )..writeAsBytesSync([1, 2]);
        await repo.addVideo(
          path: source.path,
          still: testPhoto,
          width: 1080,
          height: 1920,
          activityId: 7,
          activityName: 'Morning Run',
          format: 'story',
          settings: const {'ownVideo': true},
          now: DateTime(2026, 12, 8),
        );
        final kept = (await db.select(db.creations).get()).single;
        file = await repo.file(kept);
        still = await repo.picture(kept);
      });
      expect(file.existsSync() && still.existsSync(), isTrue);
      await tester.tap(find.text('My Creations'));
      await settle(tester);
      await tester.tap(
        find.bySemanticsLabel(RegExp('^Morning Run, Video, ')),
      );
      await settle(tester);
      expect(find.byType(CreationDetailScreen), findsOneWidget);
      expect(find.byKey(ValueKey(file.path)), findsOneWidget);
      expect(find.text('Share again'), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      await tester.runAsync(() async {
        await repo.delete((await db.select(db.creations).get()).single);
      });
      expect(file.existsSync() || still.existsSync(), isFalse);
    });
  });
}
