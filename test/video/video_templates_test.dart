import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/editor_screen.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/pro/pro_screen.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/share/saved_screen.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/templates/templates_screen.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/features/video/video_preview_screen.dart';
import 'package:run4share/features/video/video_render.dart';
import 'package:run4share/features/video/video_share_screen.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../analytics/fake_analytics.dart';
import '../helpers/pump_app.dart';
import '../photos/photo_flow_test.dart' show settle;
import '../share/fake_share_actions.dart';
import 'fake_video_exporter.dart';

void main() {
  setUpAll(initializeDateFormatting);

  group('catalogue', () {
    test('each has its own ID and a NEW tag; every sport has some', () {
      expect(videoTemplates, hasLength(37));
      expect(videoTemplates.map((t) => t.id).toSet(), hasLength(37));
      for (final t in videoTemplates) {
        expect(newItemVersions, contains(videoNewId(t.id)), reason: t.name);
      }
      expect(
        videoTemplates.map((t) => t.sport).toSet(),
        SportKind.values.toSet()..remove(SportKind.other),
      );
    });

    test('only Above the Clouds, Lift Off, Fetch and Carriage Glide are free',
        () {
      expect(
        videoTemplates.where((t) => !t.pro).map((t) => t.id),
        ['above-the-clouds', 'lift-off', 'fetch', 'carriage-glide'],
      );
    });

    test('a time counts up to itself, in as many parts', () {
      expect(timeAt('52:14', 0), '0:00');
      expect(timeAt('52:14', 0.5), '26:07');
      expect(timeAt('52:14', 1), '52:14');
      expect(timeAt('1:40:48', 0.5), '0:50:24');
    });

    test(
        'every scene draws at every moment, language and unit, even with '
        'only what it needs', () {
      for (final locale in AppLocalizations.supportedLocales) {
        for (final units in Units.values) {
          final format = ActivityFormat(
            l10n: lookupAppLocalizations(locale),
            locale: locale.toString(),
            units: units,
          );
          for (final template in videoTemplates) {
            final full = sampleActivityFor(template.sport, name: 'x');
            final bare = full.copyWith(
              averageHeartrate: const Value(null),
              calories: const Value(null),
              elevationGain: template.needs.contains(Metric.elevation)
                  ? const Value.absent()
                  : const Value(null),
            );
            for (final activity in [full, bare]) {
              final stats = SceneStats.of(activity, format);
              for (final metric in template.needs) {
                expect(stats.data.has(metric), isTrue, reason: template.name);
              }
              for (var t = 0.0; t < 6; t += 0.5) {
                final recorder = ui.PictureRecorder();
                paintVideoTemplate(
                  Canvas(recorder),
                  const Size(90, 160),
                  template,
                  t,
                  stats,
                  watermark: true,
                );
                recorder.endRecording().dispose();
              }
            }
          }
        }
      }
    });

    test('figures count up to exactly what the stickers show', () {
      final format = ActivityFormat(
        l10n: lookupAppLocalizations(const Locale('en')),
        locale: 'en',
        units: Units.km,
      );
      final stats = SceneStats.of(
        sampleActivityFor(SportKind.run, name: 'x'),
        format,
      );
      expect(stats.distanceAt(0), '0.00');
      expect(stats.distanceAt(1), '10.02');
      expect(stats.distanceAt(1), stats.data.stats[Metric.distance]!.value);
      expect(stats.stat(Metric.rate)!.label, 'PACE /KM');
    });
  });

  test('parsePath: relative commands, smooth curves, closing', () {
    expect(
      parsePath('M10 10h20v30H10z').getBounds(),
      const Rect.fromLTRB(10, 10, 30, 40),
    );
    // T mirrors the last control point: up, then down.
    final wave = parsePath('M0 0Q10 -20 20 0T40 0').getBounds();
    expect(wave.width, closeTo(40, 0.01));
    expect(wave.bottom, greaterThan(0));
  });

  group('flow', () {
    late FakeVideoExporter exporter;
    late FakeShareActions share;
    late FakeAnalytics analytics;

    Future<void> openVideos(WidgetTester tester) async {
      exporter = FakeVideoExporter();
      share = FakeShareActions();
      analytics = FakeAnalytics();
      final folder = Directory.systemTemp.createTempSync('videos');
      addTearDown(() => folder.deleteSync(recursive: true));
      final db = testDatabase();
      await tester.runAsync(() async {
        final repo = ActivityRepository(db);
        await repo.saveManual(
          name: 'Morning Run',
          sportType: 'Run',
          startLocal: DateTime.utc(2026, 11, 12, 7),
          movingTime: 1800,
          distance: 5000,
        );
        await repo.saveManual(
          name: 'Leg Day',
          sportType: 'Workout',
          startLocal: DateTime.utc(2026, 11, 11, 7),
          movingTime: 3000,
        );
      });
      await tester.pumpApp(
        overrides: [
          ...baseOverrides(db: db, share: share, analytics: analytics),
          newItemCatalogueProvider.overrideWithValue(const {}),
          videoExporterProvider.overrideWithValue(exporter),
          videoFolderProvider.overrideWithValue(() async => folder),
        ],
      );
      await settle(tester);
      await tester.tap(find.text('See all'));
      await settle(tester);
    }

    Finder tile(String name) => find.descendant(
          of: find.byType(TemplatesScreen),
          matching: find.bySemanticsLabel(RegExp('^$name, ')),
        );

    Future<void> makeClouds(WidgetTester tester) async {
      await tester.tap(tile('Above the Clouds'));
      await settle(tester);
      expect(find.byType(VideoPreviewScreen), findsOneWidget);
      await tester.tap(find.text('Use this template'));
      await settle(tester);
      // No distance: greyed, and it doesn't open.
      await tester.tap(find.text('Leg Day'));
      await settle(tester);
      expect(find.byType(EditorScreen), findsNothing);
      await tester.tap(find.text('Morning Run').last);
      await settle(tester);
      expect(find.byType(EditorScreen), findsOneWidget);
    }

    Future<void> openShare(WidgetTester tester) async {
      await tester.tap(find.text('Share'));
      await settle(tester);
      expect(find.byType(VideoShareScreen), findsOneWidget);
    }

    Future<void> tapAndWait(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await settle(tester, rounds: 40);
    }

    testWidgets('the Videos section shows videos only, and filters', (
      tester,
    ) async {
      await openVideos(tester);
      expect(tile('Above the Clouds'), findsOneWidget);
      expect(tile('Sunrise Half'), findsNothing);
      final ride = find.descendant(
        of: find.byType(ChoiceChip),
        matching: find.text('Ride'),
      );
      await tester.tap(ride);
      await settle(tester);
      expect(tile('Open Road'), findsOneWidget);
      expect(tile('Above the Clouds'), findsNothing);
    });

    testWidgets('choose an activity, save: 6 s at 30 fps, made once', (
      tester,
    ) async {
      await openVideos(tester);
      await makeClouds(tester);
      await openShare(tester);
      await tapAndWait(tester, 'Save to Photos');
      expect(exporter.frames, 180);
      expect(exporter.drawn.first, hasLength(1080 * 1920 * 4));
      expect(share.savedVideos, hasLength(1));
      expect(find.byType(SavedScreen), findsOneWidget);
      expect(find.text('Saved to Photos'), findsOneWidget);

      // Sharing reuses the file.
      tester.element(find.byType(SavedScreen)).pop();
      await settle(tester);
      await tapAndWait(tester, 'Instagram Stories');
      expect(exporter.drawn, hasLength(2));
      expect(share.shared, share.savedVideos);
      expect(share.copiedTexts, ['#run4share']);
      expect(
        analytics.events.where((e) => e.$1 == AnalyticsEvent.export),
        hasLength(2),
      );
    });

    ProviderContainer container(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(EditorScreen)));

    testWidgets(
        "in the editor: a theme replaces the scene's figures, and "
        'back; stickers and effects go on top; it can be edited again', (
      tester,
    ) async {
      await openVideos(tester);
      await makeClouds(tester);
      final scope = container(tester);
      CreationDraft draft() => scope.read(creationDraftProvider)!;
      expect(draft().sceneFigures, isTrue);
      expect(draft().sticker, isNull);
      expect(find.textContaining('Pick a theme'), findsNothing);

      await tester.tap(find.text('Theme'));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Inline Top'));
      await settle(tester);
      expect(draft().sceneFigures, isFalse);
      expect(draft().sticker, isNotNull);
      await tester.tap(find.bySemanticsLabel('In the scene'));
      await settle(tester);
      expect(draft().sceneFigures, isTrue);
      expect(draft().sticker, isNull);
      await tester.tap(find.bySemanticsLabel('Inline Top'));
      await settle(tester);
      await tester.tap(find.byTooltip('Hide themes'));
      await settle(tester);

      // The photo tool is the video's here, and can't swap it.
      await tester.tap(find.text('Video'));
      await settle(tester);
      expect(find.text('Choose from my photos'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Black & white'));
      await settle(tester);

      await openShare(tester);
      await tapAndWait(tester, 'Save to Photos');
      expect(share.savedVideos, hasLength(1));
      final creations = scope.read(creationRepositoryProvider);
      final kept = await tester.runAsync(() => creations.watchAll().first);
      final again = creations.settingsOf(kept!.single)!;
      expect(again.sceneId, 'above-the-clouds');
      expect(again.sceneFigures, isFalse);
      expect(again.themeId, 'inline-top');
      expect(again.effect, PhotoEffect.blackWhite);

      // Black and white reached the file: no colour in the first pixels.
      final frame = exporter.drawn.first;
      for (var i = 0; i < 4000; i += 4) {
        expect((frame[i] - frame[i + 2]).abs(), lessThan(3));
      }
    });

    testWidgets('a failure says so and can be tried again', (tester) async {
      await openVideos(tester);
      await makeClouds(tester);
      await openShare(tester);
      exporter.fail = const VideoException(VideoFailure.failed);
      await tapAndWait(tester, 'Save to Photos');
      expect(find.textContaining("Couldn't make the video"), findsOneWidget);
      expect(share.savedVideos, isEmpty);
      exporter.fail = null;
      await tapAndWait(tester, 'Save to Photos');
      expect(share.savedVideos, hasLength(1));
    });

    testWidgets('a Pro video without Pro leads to Pro', (tester) async {
      await openVideos(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(ChoiceChip),
          matching: find.text('Hike'),
        ),
      );
      await settle(tester);
      await tester.tap(tile('Road to the Summit'));
      await settle(tester);
      await tester.tap(find.text('Use this template'));
      await settle(tester);
      expect(find.byType(ProScreen), findsOneWidget);
    });
  });
}
