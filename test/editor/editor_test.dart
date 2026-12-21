import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/depth/depth.dart';
import 'package:run4share/features/editor/editor_screen.dart';
import 'package:run4share/features/editor/sticker_view.dart';
import 'package:run4share/features/editor/style_panels.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/pro/pro_screen.dart';
import 'package:run4share/features/share/share_actions.dart';
import 'package:run4share/features/share/share_screen.dart';
import 'package:run4share/features/stickers/activity_streams.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/features/video/video_motion.dart';
import 'package:run4share/features/video/video_render.dart';
import 'package:run4share/features/video/video_share_screen.dart';

import '../helpers/pump_app.dart';
import '../photos/fake_photo_library.dart';
import '../photos/photo_flow_test.dart' show settle;
import '../share/fake_share_actions.dart';
import '../strava/fakes.dart';
import '../video/fake_video_exporter.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  CreationDraft draft() => container.read(creationDraftProvider)!;

  Future<void> openThemes(WidgetTester tester) async {
    await tester.tap(find.text('Theme'));
    await settle(tester);
  }

  /// Scrolls the theme carousel to [name] and taps it.
  Future<void> tapTheme(WidgetTester tester, String name) async {
    // The carousel builds lazily: from the start, scroll until the
    // thumbnail exists.
    final carousel = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
    );
    // The editor opens on the toolbar: open the Theme panel first.
    if (carousel.evaluate().isEmpty) await openThemes(tester);
    tester.state<ScrollableState>(carousel).position.jumpTo(0);
    await tester.pump();
    await tester.scrollUntilVisible(
      find.bySemanticsLabel(name),
      150,
      scrollable: carousel,
    );
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(name));
    await settle(tester);
  }

  Future<void> openEditor(
    WidgetTester tester, {
    bool pro = false,
    ActivityStreams? streams,
    double? calories,
    VideoExporter? exporter,
    ShareActions? share,
    bool scenesMove = false,
  }) async {
    db = testDatabase();
    late int id;
    await tester.runAsync(() async {
      final repo = ActivityRepository(db);
      id = await repo.saveManual(
        name: 'Lunch Run',
        sportType: 'Run',
        startLocal: DateTime.utc(2026, 11, 12, 12, 31),
        movingTime: 1994,
        distance: 5020,
        calories: calories,
      );
      if (streams != null) await repo.setStreams(id, streams);
    });
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(db: db, share: share, scenesMove: scenesMove),
        if (exporter != null) videoExporterProvider.overrideWithValue(exporter),
        videoFolderProvider.overrideWithValue(
          () async => Directory.systemTemp.createTempSync('videos'),
        ),
        clockProvider.overrideWithValue(() => testNow),
        photoLibraryProvider.overrideWithValue(
          FakePhotoLibrary(),
        ),
        proAtLaunchProvider.overrideWithValue(pro),
      ],
    );
    container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    container.read(creationDraftProvider.notifier).set(
          CreationDraft(
            activityId: id,
            photoId: 'photo-0',
            format: ShareFormat.feed,
            crop: const Rect.fromLTWH(0.1, 0, 0.8, 1),
            themeId: 'inline-top',
            sticker: const StickerPlacement(center: Offset(0.5, 0.72)),
          ),
        );
    // push completes only when the editor is closed, so don't await it.
    unawaited(container.read(routerProvider).push(AppRoutes.editor));
    await settle(tester, rounds: 15);
    expect(find.byType(EditorScreen), findsOneWidget);
  }

  testWidgets('opens on the toolbar: every tool in sight', (tester) async {
    await openEditor(tester);
    for (final tool in [
      'Theme',
      'Text',
      'Your data',
      'Photo',
      'Motion',
    ]) {
      expect(find.text(tool), findsOneWidget);
    }
    expect(find.text('14 themes · more added over time'), findsNothing);
    expect(draft().themeId, 'inline-top', reason: 'the sticker is placed');
  });

  testWidgets('undo and redo: every change, one step each', (tester) async {
    await openEditor(tester);
    Future<void> tapTool(String tip) async {
      await tester.tap(find.byTooltip(tip));
      await settle(tester);
    }

    bool enabled(String tip) =>
        tester
            .widget<IconButton>(
              find.ancestor(
                of: find.byTooltip(tip),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed !=
        null;
    expect(enabled('Undo'), isFalse, reason: 'nothing changed yet');

    await openThemes(tester);
    await tapTheme(tester, 'Big Distance');
    final drafts = container.read(creationDraftProvider.notifier);
    final placed = draft().sticker!;
    // A drag: many small moves, one step.
    for (var i = 1; i <= 20; i++) {
      drafts.place(placed.copyWith(center: Offset(0.5, 0.2 + i / 100)));
    }
    drafts.setEffect(PhotoEffect.blackWhite);
    await settle(tester);

    await tapTool('Undo');
    expect(draft().effect, PhotoEffect.none);
    expect(draft().sticker!.center.dy, closeTo(0.4, 0.001));
    await tapTool('Undo');
    expect(draft().sticker!.center, const Offset(0.5, 0.2));
    await tapTool('Undo');
    expect(draft().themeId, 'inline-top');
    expect(enabled('Undo'), isFalse);

    await tapTool('Redo');
    expect(draft().themeId, 'big-distance');
    // Something new after Undo: nothing left to redo.
    drafts.setColour(StickerColour.red);
    await settle(tester);
    expect(enabled('Redo'), isFalse);
  });

  testWidgets('themes: choose, and unusable ones say why', (tester) async {
    await openEditor(tester);
    await openThemes(tester);

    expect(find.text('14 themes · more added over time'), findsOneWidget);

    await tapTheme(tester, 'Heart Ring');
    expect(find.text('No heart rate in this activity'), findsOneWidget);
    expect(draft().themeId, 'inline-top');

    await tapTheme(tester, 'Big Distance');
    expect(draft().themeId, 'big-distance');
    expect(draft().sticker?.center, const Offset(0.5, 0.2));
    expect(
      await tester.runAsync(() => db.readPreference(themePreference)),
      'big-distance',
    );
  });

  testWidgets('select, move, remove and bring back the sticker', (
    tester,
  ) async {
    await openEditor(tester);
    final sticker = find.byType(StickerView).first;

    await tester.tap(sticker);
    await settle(tester);
    expect(find.bySemanticsLabel('Remove sticker'), findsOneWidget);
    expect(find.bySemanticsLabel('Rotate sticker'), findsOneWidget);
    // Selecting closes the theme carousel; the toolbar shows instead.
    expect(find.text('13 themes · more added over time'), findsNothing);

    final before = draft().sticker!.center;
    await tester.drag(sticker, const Offset(0, -60));
    await settle(tester);
    expect(draft().sticker!.center.dy, lessThan(before.dy));
    expect(draft().sticker!.center.dx, closeTo(before.dx, 0.001));

    await tester.tap(find.bySemanticsLabel('Remove sticker'));
    await settle(tester);
    expect(draft().sticker, isNull);
    expect(find.text('Pick a theme to add the sticker back'), findsOneWidget);

    await tester.tap(find.text('Theme'));
    await settle(tester);
    await tapTheme(tester, 'Inline Top');
    expect(draft().sticker, isNotNull);
    expect(draft().themeId, 'inline-top');
  });

  testWidgets('text colour and background from the sticker handles', (
    tester,
  ) async {
    await openEditor(tester);
    await tester.tap(find.byType(StickerView).first);
    await settle(tester);

    await tester.tap(find.bySemanticsLabel('Text colour'));
    await settle(tester);
    expect(find.text('Text colour'), findsOneWidget);
    expect(find.text('White'), findsOneWidget, reason: 'current colour');

    await tester.tap(find.bySemanticsLabel('Amber'));
    await settle(tester);
    expect(draft().style.colour, StickerColour.amber);
    expect(find.text('Amber'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Surface'));
    await settle(tester);
    expect(find.text('Transparent'), findsWidgets);

    final slider = find.byType(BackgroundSlider);
    final box = tester.getRect(slider);
    await tester.tapAt(Offset(box.right - 4, box.center.dy));
    await settle(tester);
    expect(draft().style.background, 1);
    expect(find.text('Black 100%'), findsOneWidget);

    await tester.tapAt(box.center);
    await settle(tester);
    expect(draft().style.background, 0, reason: 'snaps to transparent');

    await tester.tapAt(Offset(box.left + box.width * 0.2, box.center.dy));
    await settle(tester);
    expect(draft().style.background, lessThan(0));
    expect(find.textContaining('White '), findsOneWidget);

    // Tapping the photo closes the style panel.
    await tester.tapAt(
      tester.getTopLeft(find.byType(StickerView).first) - const Offset(0, 30),
    );
    await settle(tester);
    expect(find.byType(BackgroundSlider), findsNothing);
  });

  testWidgets('Surface: painted on the photo, at an angle; Pro to share', (
    tester,
  ) async {
    await openEditor(tester);
    await tester.tap(find.byType(StickerView).first);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Surface'));
    await settle(tester);
    await tester.tap(find.text('Painted'));
    await settle(tester);
    expect(draft().sticker!.surface.look, SurfaceLook.painted);
    // Paint has no colour or backing to choose.
    expect(find.bySemanticsLabel('Text colour'), findsNothing);
    expect(find.byType(BackgroundSlider), findsNothing);

    await tester.drag(find.byType(Slider).first, const Offset(400, 0));
    await settle(tester);
    expect(draft().sticker!.surface.tilt, StickerSurface.maxTilt);
    expect(find.text('20°'), findsOneWidget);

    // The slanted sticker still follows the finger, and stays painted.
    final before = draft().sticker!;
    await tester.drag(
      find.byType(StickerView).first,
      const Offset(0, -60),
      warnIfMissed: false,
    );
    await settle(tester);
    expect(draft().sticker!.center.dy, lessThan(before.center.dy));
    expect(draft().sticker!.surface, before.surface);

    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(find.text('Pro on this image'), findsOneWidget);
  });

  testWidgets('Share opens the share screen', (tester) async {
    await openEditor(tester);
    await tester.tap(find.text('Share'));
    await settle(tester, rounds: 15);
    expect(find.byType(ShareScreen), findsOneWidget);
  });

  Future<void> openStickers(WidgetTester tester) async {
    await tester.tap(find.text('Text'));
    await settle(tester);
  }

  Future<void> openData(WidgetTester tester) async {
    await tester.tap(find.text('Your data'));
    await settle(tester);
  }

  testWidgets('Your data is its own tool; Text no longer lists it', (
    tester,
  ) async {
    await openEditor(tester);
    await openStickers(tester);
    expect(find.text('YOUR DATA', skipOffstage: false), findsNothing);
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);

    await tester.tap(find.text('Your data'));
    await settle(tester);
    // A manual run without a route, shoe or streams.
    expect(find.text('Your data'), findsOneWidget, reason: 'panel title');
    expect(find.text('Text'), findsNothing, reason: 'toolbar hidden');
  });

  testWidgets('Activity stickers without Pro lead to the Pro screen',
      (tester) async {
    await openEditor(tester);
    await openStickers(tester);
    expect(find.text('For this activity'.toUpperCase()), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Start time'));
    await settle(tester);
    expect(find.byType(ProScreen), findsOneWidget);
    expect(draft().extras, isEmpty);
  });

  testWidgets('Surface on an extra sticker leaves the theme sticker alone', (
    tester,
  ) async {
    await openEditor(tester, pro: true);
    await openStickers(tester);
    await tester.tap(find.bySemanticsLabel('Start time'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Surface'));
    await settle(tester);
    expect(find.byType(BackgroundSlider), findsNothing);
    await tester.tap(find.text('Light'));
    await settle(tester);
    expect(
      draft().extras.single.placement.surface.look,
      SurfaceLook.light,
    );
    expect(draft().sticker!.surface, StickerSurface.flat);
    await tester.tap(find.text('Share'));
    await settle(tester, rounds: 15);
    expect(find.byType(ShareScreen), findsOneWidget);
  });

  testWidgets('with Pro: add, recolour and remove extra stickers', (
    tester,
  ) async {
    await openEditor(tester, pro: true);
    await openStickers(tester);

    await tester.tap(find.bySemanticsLabel('Start time'));
    await settle(tester);
    expect(draft().extras.single.kind, ExtraKind.time);
    expect(find.text('12:31'), findsOneWidget, reason: 'the start time');
    // The new sticker is selected: its handles are showing.
    expect(find.bySemanticsLabel('Remove sticker'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Text colour'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Red'));
    await settle(tester);
    expect(draft().extras.single.colour, StickerColour.red);
    expect(draft().style.colour, isNull, reason: 'theme sticker untouched');

    await tester.tap(find.bySemanticsLabel('Remove sticker'));
    await settle(tester);
    expect(draft().extras, isEmpty);
    expect(draft().sticker, isNotNull, reason: 'theme sticker stays');

    // Their own words, free, typed on the typing screen.
    await openStickers(tester);
    await tester.tap(find.text('Type your own…'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Sunday reset');
    await settle(tester);
    expect(find.text('12 / 60'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(draft().extras.single.kind, ExtraKind.text);
    expect(draft().extras.single.value, 'Sunday reset');
    expect(find.text('Sunday reset'), findsOneWidget, reason: 'on the image');

    // A double tap edits it again: capitals, then the new words.
    await tester.tap(find.text('Sunday reset'));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('Sunday reset'));
    await settle(tester);
    expect(find.text('12 / 60'), findsOneWidget, reason: 'typing screen');
    await tester.tap(find.byTooltip('Capitals'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Core day');
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(draft().extras.single.value, 'CORE DAY');
    expect(draft().extras.single.look?.upper, isTrue);

    // Emptied, it goes.
    await tester.tap(find.text('CORE DAY'));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('CORE DAY'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(draft().extras, isEmpty);
  });

  testWidgets('chart stickers appear only for the streams the activity has', (
    tester,
  ) async {
    await openEditor(tester, pro: true);
    await openData(tester);
    for (final chart in ['Heart rate', 'Pace', 'Elevation']) {
      expect(
        find.bySemanticsLabel(chart, skipOffstage: false),
        findsNothing,
        reason: 'a manual run has no streams',
      );
    }
  });

  testWidgets('with heart rate and speed: both charts, real figures', (
    tester,
  ) async {
    // 1994 s at 1000/300 m/s (5:00 /km), heart rate 150, no altitude.
    final streams = ActivityStreams.fromStrava({
      'time': {
        'data': [for (var t = 0; t <= 1994; t++) t],
      },
      'velocity_smooth': {
        'data': [for (var t = 0; t <= 1994; t++) 1000 / 300],
      },
      'heartrate': {
        'data': [for (var t = 0; t <= 1994; t++) 150],
      },
    });
    await openEditor(tester, pro: true, streams: streams);
    await openData(tester);
    expect(
      find.bySemanticsLabel('Elevation', skipOffstage: false),
      findsNothing,
    );

    final heart = find.bySemanticsLabel('Heart rate', skipOffstage: false);
    await tester.ensureVisible(heart);
    await settle(tester);
    await tester.tap(heart);
    await settle(tester);
    expect(draft().extras.single.kind, ExtraKind.heartRate);
    expect(find.text('Avg 150 bpm'), findsWidgets);

    await tester.tap(find.text('Your data'));
    await settle(tester);
    final pace = find.bySemanticsLabel('Pace', skipOffstage: false);
    await tester.ensureVisible(pace);
    await settle(tester);
    await tester.tap(pace);
    await settle(tester);
    expect(draft().extras.last.kind, ExtraKind.pace);
    expect(find.text('Avg 5:00 /km'), findsWidgets);
  });

  testWidgets('Your data without Pro leads to the Pro screen', (tester) async {
    await openEditor(
      tester,
      streams: ActivityStreams.fromStrava({
        'time': {
          'data': [for (var t = 0; t <= 1994; t++) t],
        },
        'heartrate': {
          'data': [for (var t = 0; t <= 1994; t++) 150],
        },
      }),
    );
    await openData(tester);
    await tester.tap(find.bySemanticsLabel('Heart rate'));
    await settle(tester);
    expect(find.byType(ProScreen), findsOneWidget);
    expect(draft().extras, isEmpty);
  });

  testWidgets('Pro themes: badged and locked without Pro, usable with it', (
    tester,
  ) async {
    await openEditor(tester);
    await openThemes(tester);
    // Free themes carry no badge; Pro ones do.
    expect(find.text('PRO'), findsNothing, reason: 'first themes are free');
    await tapTheme(tester, 'Race Bib');
    expect(find.byType(ProScreen), findsOneWidget);
    expect(draft().themeId, 'inline-top');
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    expect(find.text('PRO'), findsWidgets, reason: 'Pro thumbnails badged');
  });

  testWidgets('with Pro the new themes apply', (tester) async {
    await openEditor(tester, pro: true);
    for (final (name, id) in [
      ('Race Bib', 'race-bib'),
      ('Receipt', 'receipt'),
      ('Scoreboard', 'scoreboard'),
    ]) {
      await tapTheme(tester, name);
      expect(draft().themeId, id);
    }
    await tapTheme(tester, 'Receipt');
    expect(find.text('TOTAL'), findsWidgets, reason: 'the receipt drew');
    expect(find.text('PRO'), findsNothing, reason: 'no badges with Pro');
  });

  testWidgets('Pro stickers without Pro: Share asks first', (tester) async {
    await openEditor(tester);
    // As a free template (Sunrise Half) would leave it: a chart on it.
    container.read(creationDraftProvider.notifier).addExtra(
          ExtraKind.pace,
          '',
        );
    await settle(tester);
    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(find.text('Pro on this image'), findsOneWidget);
    expect(find.byType(ShareScreen), findsNothing);

    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.byType(EditorScreen), findsOneWidget);

    await tester.tap(find.text('Share'));
    await settle(tester);
    await tester.tap(find.text('See Pro'));
    await settle(tester);
    expect(find.byType(ProScreen), findsOneWidget);
  });

  testWidgets('free stickers without Pro: Share goes straight on', (
    tester,
  ) async {
    await openEditor(tester);
    container.read(creationDraftProvider.notifier)
      ..addExtra(ExtraKind.label, 'record')
      ..addExtra(ExtraKind.route, 'neon');
    await settle(tester);
    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(find.text('Pro on this image'), findsNothing);
    expect(find.byType(ShareScreen), findsOneWidget);
  });

  testWidgets('toolbar: no PRO marks, free and Pro told apart on tiles', (
    tester,
  ) async {
    await openEditor(tester);
    expect(find.text('PRO'), findsNothing, reason: 'tools hold free items');
    await tester.tap(find.text('Text'));
    await settle(tester);
    // Start time and the day of the week are Pro.
    expect(find.text('PRO'), findsWidgets);
  });

  testWidgets('a new Pro tile says NEW and PRO, not only NEW', (
    tester,
  ) async {
    await openEditor(tester, calories: 365);
    await openStickers(tester);
    // Your text (NEW, free), start time (PRO), calories and weekday (NEW
    // and PRO).
    expect(find.text('NEW', skipOffstage: false), findsNWidgets(3));
    expect(find.text('PRO', skipOffstage: false), findsNWidgets(3));
  });

  testWidgets('without Pro stickers, Share goes straight on', (tester) async {
    await openEditor(tester);
    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(find.text('Pro on this image'), findsNothing);
    expect(find.byType(ShareScreen), findsOneWidget);
  });

  testWidgets('Photo tool: effects on the photo, Pro to share', (
    tester,
  ) async {
    await openEditor(tester);
    await tester.tap(find.text('Photo'));
    await settle(tester);
    expect(find.bySemanticsLabel('None'), findsOneWidget);
    expect(find.text('PRO'), findsWidgets, reason: 'effects marked Pro');

    await tester.tap(find.bySemanticsLabel('High contrast'));
    await settle(tester);
    expect(draft().effect, PhotoEffect.highContrast);
    // Applied to the photo on the canvas (plus the panel's previews).
    expect(find.byType(ColorFiltered), findsWidgets);

    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(find.text('Pro on this image'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);

    // Black & White is free (phase 23): shares freely.
    await tester.tap(find.bySemanticsLabel('Black & white'));
    await settle(tester);
    expect(draft().effect, PhotoEffect.blackWhite);
    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(find.byType(ShareScreen), findsOneWidget);
  });

  testWidgets('Motion: a photo becomes a video; Pro to share', (tester) async {
    await openEditor(tester);
    await tester.tap(find.text('Motion'));
    await settle(tester);
    expect(find.textContaining('becomes a 6-second video'), findsNothing);
    // Only for the user's own clips.
    expect(find.text('Behind bright areas'), findsNothing);
    await tester.tap(find.text('Count up'));
    await settle(tester);
    expect(draft().motion, VideoMotion.countUp);
    expect(find.textContaining('becomes a 6-second video'), findsOneWidget);

    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(find.text('Pro on this video'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    // Still again: an image, and free.
    await tester.tap(find.text('Still'));
    await settle(tester);
    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(find.byType(ShareScreen), findsOneWidget);
  });

  testWidgets('a photo with motion is saved as an MP4 in its own format', (
    tester,
  ) async {
    final exporter = FakeVideoExporter();
    final share = FakeShareActions();
    await openEditor(tester, pro: true, exporter: exporter, share: share);
    container.read(creationDraftProvider.notifier)
      ..setMotion(VideoMotion.fadeIn)
      ..setAppear(const Duration(seconds: 1));
    await settle(tester);
    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(find.byType(VideoShareScreen), findsOneWidget);
    expect(find.textContaining('1080 × 1350'), findsOneWidget);
    await tester.tap(find.text('Save to Photos'));
    await settle(tester, rounds: 40);
    expect(share.savedVideos, hasLength(1));
    expect(exporter.frames, 180);
    final [first, last] = exporter.drawn;
    expect(first, hasLength(1080 * 1350 * 4));
    // No stats yet in the first frame, all of them in the last.
    expect(listEquals(first, last), isFalse);
    final kept = await tester.runAsync(
      () => container.read(creationRepositoryProvider).watchAll().first,
    );
    final again =
        container.read(creationRepositoryProvider).settingsOf(kept!.single)!;
    expect(again.motion, VideoMotion.fadeIn);
    expect(again.appear, const Duration(seconds: 1));
    expect((kept.single.width, kept.single.height), (1080, 1350));
  });

  testWidgets('motion and Colour pop: the person in colour in the video', (
    tester,
  ) async {
    final exporter = FakeVideoExporter();
    await openEditor(tester, pro: true, exporter: exporter);
    container.read(creationDraftProvider.notifier)
      ..setPhoto('photo:1', const Rect.fromLTWH(0, 0, 1, 1))
      ..setMotion(VideoMotion.fadeIn)
      ..place(const StickerPlacement(center: Offset(0.5, 0.5), scale: 2))
      ..setDepthMode(DepthMode.behind)
      ..setColourPop(on: true);
    await settle(tester);
    await tester.tap(find.text('Share'));
    await settle(tester);
    await tester.tap(find.text('Save to Photos'));
    await settle(tester, rounds: 40);
    List<int> at(Uint8List frame, double x, double y) => frame.sublist(
          ((y * 1350).floor() * 1080 + (x * 1080).floor()) * 4,
          ((y * 1350).floor() * 1080 + (x * 1080).floor()) * 4 + 3,
        );
    final [_, last] = exporter.drawn;
    final around = at(last, 0.1, 0.1);
    expect(around.toSet(), hasLength(1), reason: 'grey');
    // The fake person, 0.4 to 0.6: the photo's colour, no sticker on it.
    for (var y = 0.02; y < 0.95; y += 0.01) {
      expect(at(last, 0.5, y), [200, 120, 60]);
    }
  });

  testWidgets('the figures run while nothing is selected', (tester) async {
    await openEditor(tester, scenesMove: true);
    container
        .read(creationDraftProvider.notifier)
        .setMotion(VideoMotion.countUp);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('5.02', findRichText: true), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('5.02', findRichText: true), findsOneWidget);
    // Round again, but a selected sticker shows its final figures.
    await tester.pump(const Duration(milliseconds: 2900));
    expect(find.textContaining('5.02', findRichText: true), findsNothing);
    await tester.tapAt(tester.getCenter(find.byType(StickerView)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('5.02', findRichText: true), findsOneWidget);
  });

  testWidgets('with Pro an effect shares straight on', (tester) async {
    await openEditor(tester, pro: true);
    container.read(creationDraftProvider.notifier).setEffect(
          PhotoEffect.highContrast,
        );
    await settle(tester);
    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(find.text('Pro on this image'), findsNothing);
    expect(find.byType(ShareScreen), findsOneWidget);
  });

  testWidgets('calories as food: banana free, pizza Pro, surprise free', (
    tester,
  ) async {
    await openEditor(tester, calories: 420);
    await tester.tap(find.text('Your data'));
    await settle(tester);
    expect(find.text('CALORIES AS FOOD'), findsOneWidget);

    await tester.ensureVisible(find.text('Banana'));
    await settle(tester);
    await tester.tap(find.text('Banana'));
    await settle(tester);
    expect(draft().extras.single.kind, ExtraKind.food);
    expect(draft().extras.single.value, 'banana');
    expect(find.text('≈ 4 BANANAS'), findsOneWidget);

    await tester.tap(find.text('Your data'));
    await settle(tester);
    // The foods scroll sideways; pizza is further along.
    await tester.ensureVisible(find.text('Banana'));
    await settle(tester);
    // Held as a widget: the finder from Banana dies once it scrolls away.
    final row = tester.widget(
      find
          .ancestor(
            of: find.text('Banana'),
            matching: find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
            ),
          )
          .first,
    );
    await tester.scrollUntilVisible(
      find.text('Slice of pizza'),
      120,
      scrollable: find.byWidget(row),
    );
    await settle(tester);
    await tester.tap(find.text('Slice of pizza'));
    await settle(tester);
    expect(find.byType(ProScreen), findsOneWidget);
    expect(draft().extras, hasLength(1));
    // The Pro screen's Close (the panel's is underneath).
    await tester.tap(find.byTooltip('Close').last);
    await settle(tester);

    // Still in Your data: back along the row to Surprise me.
    await tester.scrollUntilVisible(
      find.text('Surprise me'),
      -120,
      scrollable: find.byWidget(row),
    );
    await settle(tester);
    await tester.tap(find.text('Surprise me'));
    await settle(tester);
    expect(draft().extras, hasLength(2));
    expect(draft().extras.last.value, isIn(['banana', 'burger']));
  });
}
