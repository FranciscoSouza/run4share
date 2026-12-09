import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/depth/cut_out.dart';
import 'package:run4share/features/depth/depth.dart';
import 'package:run4share/features/depth/depth_panels.dart';
import 'package:run4share/features/depth/subject_segmenter.dart';
import 'package:run4share/features/depth/touch_up_screen.dart';
import 'package:run4share/features/editor/editor_screen.dart';
import 'package:run4share/features/editor/sticker_view.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/share/share_screen.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../helpers/pump_app.dart';
import '../photos/fake_photo_library.dart';
import '../photos/photo_flow_test.dart' show settle;
import '../strava/fakes.dart';
import 'fake_segmenter.dart';

const _centre = StickerPlacement(center: Offset(0.5, 0.5));

CreationDraft _draft({
  List<ExtraKind> extras = const [],
  String photoId = 'photo:1',
}) =>
    CreationDraft(
      activityId: 1,
      photoId: photoId,
      format: ShareFormat.square,
      crop: const Rect.fromLTWH(0, 0, 1, 1),
      themeId: 'big-distance',
      sticker: _centre,
      extras: [
        for (final (i, kind) in extras.indexed)
          ExtraSticker(
            id: i,
            kind: kind,
            value: kind == ExtraKind.route ? 'neon' : 'record',
            placement: _centre,
          ),
      ],
    );

void main() {
  group('the draft', () {
    test('Behind puts all behind; Weave loops the route round', () {
      final draft = _draft(extras: [ExtraKind.label, ExtraKind.route]);
      expect(draft.depthMode, DepthMode.flat);
      expect(draft.usesDepth, isFalse);

      final behind = draft.inMode(DepthMode.behind);
      expect(behind.sticker!.layer, StickerLayer.behind);
      expect(behind.extras.map((e) => e.placement.layer).toSet(), {
        StickerLayer.behind,
      });
      expect(behind.usesDepth, isTrue);

      final weave = behind.inMode(DepthMode.weave);
      expect(weave.sticker!.layer, StickerLayer.behind);
      expect(weave.extras.map((e) => e.placement.layer), [
        StickerLayer.behind,
        StickerLayer.through,
      ]);
      // No route to weave with: the theme sticker does it.
      expect(
        _draft().inMode(DepthMode.weave).sticker!.layer,
        StickerLayer.through,
      );
    });

    test('new stickers follow the mode, unless set one by one', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(creationDraftProvider.notifier)
        ..set(_draft())
        ..setDepthMode(DepthMode.weave)
        ..addExtra(ExtraKind.route, 'neon');
      CreationDraft draft() => container.read(creationDraftProvider)!;
      expect(draft().sticker!.layer, StickerLayer.behind);
      expect(draft().extras.single.placement.layer, StickerLayer.through);

      notifier.setTheme('pills', const Offset(0.5, 0.2));
      expect(draft().sticker!.layer, StickerLayer.behind);

      notifier
        ..place(draft().sticker!.copyWith(layer: StickerLayer.front))
        ..addExtra(ExtraKind.label, 'record');
      expect(draft().depthMode, isNull);
      expect(draft().sticker!.layer, StickerLayer.front);
      expect(draft().extras.last.placement.layer, StickerLayer.front);
    });

    test('Behind you is free; more needs Pro', () {
      final draft = _draft(extras: [ExtraKind.route]);
      expect(draftNeedsPro(draft.inMode(DepthMode.behind)), isFalse);
      expect(draftNeedsPro(draft.inMode(DepthMode.weave)), isTrue);
      final pop = draft.copyWith(depth: const DepthSettings(colourPop: true));
      expect(draftNeedsPro(pop), isTrue);
      final mixed = draft.copyWith(
        sticker: _centre.copyWith(layer: StickerLayer.behind),
      );
      expect(draftNeedsPro(mixed), isTrue);
    });

    test("only the user's own pictures have depth", () {
      for (final (id, can) in [
        ('photo:a', true),
        ('strava:a', true),
        ('template:a', false),
        ('background:a', false),
        ('video:a', false),
      ]) {
        final draft = _draft(photoId: id).inMode(DepthMode.weave);
        expect(draft.canHaveDepth, can, reason: id);
        expect(draft.usesDepth, can, reason: id);
        expect(draft.depthNeedsPro, can, reason: id);
      }
    });

    test('is saved, and older creations are flat', () {
      final draft =
          _draft(extras: [ExtraKind.route]).inMode(DepthMode.weave).copyWith(
                depth: const DepthSettings(
                  mode: DepthMode.weave,
                  colourPop: true,
                  strokes: [
                    MaskStroke(
                      add: false,
                      width: 0.1,
                      points: [Offset(0.25, 0.5), Offset(0.3, 0.6)],
                    ),
                  ],
                ),
              );
      final json =
          jsonDecode(jsonEncode(draft.toJson())) as Map<String, Object?>;
      final back = CreationDraft.fromJson(json)!;
      expect(back.depthMode, DepthMode.weave);
      expect(back.depth.colourPop, isTrue);
      expect(back.depth.strokes.single.add, isFalse);
      expect(back.depth.strokes.single.points.last, const Offset(0.3, 0.6));

      json.remove('depth');
      (json['sticker']! as Map).remove('layer');
      for (final extra in json['extras']! as List) {
        (extra as Map).remove('layer');
      }
      final old = CreationDraft.fromJson(json)!;
      expect(old.usesDepth, isFalse);
      expect(old.depthMode, DepthMode.flat);
    });

    test('another photo forgets the touch-ups', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(creationDraftProvider.notifier)
        ..set(_draft().inMode(DepthMode.behind))
        ..setStrokes(const [
          MaskStroke(add: true, width: 0.1, points: [Offset.zero]),
        ])
        ..setPhoto('photo:2', const Rect.fromLTWH(0, 0, 1, 1));
      final draft = container.read(creationDraftProvider)!;
      expect(draft.depth.strokes, isEmpty);
      expect(draft.depthMode, DepthMode.behind);
    });
  });

  group('the canvas', () {
    const photo = Color(0xFF3060C0);
    const sticker = Color(0xFFFF8000);

    /// The colour at [points] (fractions) of a photo with a red person
    /// down the middle and one sticker over everything.
    Future<List<Color>> colours(
      WidgetTester tester,
      List<Offset> points, {
      StickerLayer? layer,
      bool loops = false,
      bool pop = false,
      double opacity = 1,
    }) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox.square(
                dimension: 200,
                child: StoryCanvas(
                  format: ShareFormat.square,
                  watermark: false,
                  cutOut: maskOf(const Rect.fromLTRB(0.4, 0, 0.6, 1)),
                  colourPop: pop,
                  background: const ColoredBox(color: photo),
                  extras: [
                    if (layer != null)
                      CanvasItem(
                        id: 1,
                        loops: loops,
                        placement: StickerPlacement(
                          center: const Offset(0.5, 0.5),
                          layer: layer,
                        ),
                        child: Opacity(
                          opacity: opacity,
                          child: const SizedBox.square(
                            dimension: 800,
                            child: ColoredBox(color: sticker),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      late ByteData data;
      await tester.runAsync(() async {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        data = (await (await box.toImage()).toByteData())!;
      });
      return [
        for (final p in points)
          () {
            final i = ((p.dy * 200).floor() * 200 + (p.dx * 200).floor()) * 4;
            return Color.fromARGB(
              data.getUint8(i + 3),
              data.getUint8(i),
              data.getUint8(i + 1),
              data.getUint8(i + 2),
            );
          }(),
      ];
    }

    const left = Offset(0.3, 0.5);
    const onPerson = Offset(0.5, 0.45);

    testWidgets('behind: the person covers the sticker', (tester) async {
      expect(
        await colours(tester, [left, onPerson], layer: StickerLayer.front),
        [sticker, sticker],
      );
      expect(
        await colours(tester, [left, onPerson], layer: StickerLayer.behind),
        [sticker, photo],
      );
    });

    testWidgets("through: the left half in front, or a route's lower half", (
      tester,
    ) async {
      const west = Offset(0.45, 0.3);
      const east = Offset(0.55, 0.3);
      const low = Offset(0.55, 0.7);
      const points = [west, east, low];
      expect(
        await colours(tester, points, layer: StickerLayer.through),
        [sticker, photo, photo],
      );
      expect(
        await colours(
          tester,
          points,
          layer: StickerLayer.through,
          loops: true,
        ),
        [photo, photo, sticker],
      );
    });

    testWidgets('Colour pop: the photo is grey, the person is not', (
      tester,
    ) async {
      final [around, person] =
          await colours(tester, [left, onPerson], pop: true);
      expect(person, photo);
      expect(around.r, around.g);
      expect(around.g, around.b);
    });

    testWidgets('strokes add to the cut-out and take away', (tester) async {
      await tester.runAsync(() async {
        final image = await paintedMask(
          maskOf(const Rect.fromLTRB(0.4, 0, 0.6, 1)),
          const [
            MaskStroke(add: true, width: 0.1, points: [Offset(0.2, 0.5)]),
            MaskStroke(
              add: false,
              width: 0.1,
              points: [Offset(0.3, 0.8), Offset(0.7, 0.8)],
            ),
          ],
          ShareFormat.square,
        );
        final data = (await image.toByteData())!;
        int alpha(double x, double y) => data.getUint8(
              ((y * maskWidth).floor() * maskWidth + (x * maskWidth).floor()) *
                      4 +
                  3,
            );
        expect(alpha(0.5, 0.5), 255, reason: 'found');
        expect(alpha(0.2, 0.5), 255, reason: 'added');
        expect(alpha(0.5, 0.8), 0, reason: 'taken away');
        expect(alpha(0.1, 0.1), 0);
      });
    });
  });

  group('the editor', () {
    late ProviderContainer container;
    late FakeSegmenter segmenter;

    CreationDraft draft() => container.read(creationDraftProvider)!;

    Future<void> open(WidgetTester tester, {String photo = 'photo:1'}) async {
      final db = testDatabase();
      late int id;
      await tester.runAsync(() async {
        id = await ActivityRepository(db).saveManual(
          name: 'Lunch Run',
          sportType: 'Run',
          startLocal: DateTime.utc(2026, 11, 12, 12, 31),
          movingTime: 1994,
          distance: 5020,
        );
      });
      await tester.pumpApp(
        overrides: [
          ...baseOverrides(db: db, segmenter: segmenter),
          clockProvider.overrideWithValue(() => testNow),
          photoLibraryProvider.overrideWithValue(FakePhotoLibrary()),
        ],
      );
      container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      container.read(creationDraftProvider.notifier).set(
            CreationDraft(
              activityId: id,
              photoId: photo,
              format: ShareFormat.feed,
              crop: const Rect.fromLTWH(0.1, 0, 0.8, 1),
              themeId: 'inline-top',
              sticker: const StickerPlacement(center: Offset(0.5, 0.5)),
            ),
          );
      unawaited(container.read(routerProvider).push(AppRoutes.editor));
      await settle(tester, rounds: 15);
      expect(find.byType(EditorScreen), findsOneWidget);
    }

    Future<void> tap(WidgetTester tester, Finder what) async {
      await tester.tap(what);
      await settle(tester);
    }

    setUp(() => segmenter = FakeSegmenter());

    testWidgets("a template's picture has no Depth", (tester) async {
      await open(tester, photo: 'background:dawn');
      expect(find.text('Motion'), findsOneWidget);
      expect(find.text('Depth'), findsNothing);
      await tap(tester, find.byType(StickerView).first);
      expect(find.bySemanticsLabel('Layer'), findsNothing);
    });

    testWidgets('Behind you, then shared free with the person in front', (
      tester,
    ) async {
      await open(tester);
      expect(segmenter.asked, 0, reason: 'not before it is needed');
      await tap(tester, find.text('Depth'));
      expect(segmenter.asked, 1);
      await tap(tester, find.bySemanticsLabel('Behind you'));
      expect(draft().sticker!.layer, StickerLayer.behind);

      await tap(tester, find.text('Share'));
      expect(find.byType(ShareScreen), findsOneWidget);
      final shared = tester.widget<StoryCanvas>(
        find.descendant(
          of: find.byType(ShareScreen),
          matching: find.byType(StoryCanvas),
        ),
      );
      expect(shared.cutOut, isNotNull);
      expect(segmenter.asked, 1, reason: 'found once');
    });

    testWidgets('Weave and Colour pop can be tried; Share asks for Pro', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, find.text('Depth'));
      await tap(tester, find.text('Colour pop'));
      expect(draft().depth.colourPop, isTrue);
      await tap(tester, find.bySemanticsLabel('Weave'));
      expect(draft().depthMode, DepthMode.weave);
      await tap(tester, find.text('Share'));
      expect(find.text('Pro on this image'), findsOneWidget);
    });

    testWidgets("one sticker's layer, from its handle", (tester) async {
      await open(tester);
      await tap(tester, find.byType(StickerView).first);
      await tap(tester, find.bySemanticsLabel('Layer'));
      expect(find.byType(LayerPanel), findsOneWidget);
      await tap(tester, find.text('Through'));
      expect(draft().sticker!.layer, StickerLayer.through);
      expect(
        find.text('One side passes in front, the other behind.'),
        findsOneWidget,
      );
    });

    testWidgets('nobody found: paint the subject by hand', (tester) async {
      segmenter.person = null;
      await open(tester);
      await tap(tester, find.text('Depth'));
      expect(
        find.text('We couldn’t find a person or object in this photo.'),
        findsOneWidget,
      );
      await tap(tester, find.text('Paint the subject yourself'));
      expect(find.byType(TouchUpScreen), findsOneWidget);
      final picture = find.descendant(
        of: find.byType(TouchUpScreen),
        matching: find.byType(ClipRRect),
      );
      final middle = tester.getCenter(picture.first);
      await tester.dragFrom(middle, const Offset(40, 60));
      await settle(tester);
      await tester.tapAt(middle - const Offset(60, 0));
      await settle(tester);
      await tap(tester, find.text('Undo'));
      await tap(tester, find.text('Done'));
      await settle(tester);

      final stroke = draft().depth.strokes.single;
      expect(stroke.add, isTrue);
      expect(stroke.points.first.dx, closeTo(0.5, 0.01));
      expect(stroke.points.last.dy, greaterThan(0.55));
      // Now there's a subject: the choices are there.
      expect(find.bySemanticsLabel('Behind you'), findsOneWidget);
    });

    testWidgets('two fingers zoom and leave no stroke', (tester) async {
      await open(tester);
      unawaited(container.read(routerProvider).push(AppRoutes.touchUp));
      await settle(tester);
      final middle = tester.getCenter(
        find
            .descendant(
              of: find.byType(TouchUpScreen),
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      final a = await tester.startGesture(middle - const Offset(20, 0));
      final b = await tester.startGesture(middle + const Offset(20, 0));
      await a.moveBy(const Offset(-40, 0));
      await b.moveBy(const Offset(40, 0));
      await a.up();
      await b.up();
      await settle(tester);
      // Zoomed three times, the same brush paints three times finer.
      await tester.tapAt(middle);
      await settle(tester);
      await tap(tester, find.text('Done'));
      final stroke = draft().depth.strokes.single;
      expect(stroke.points.single.dx, closeTo(0.5, 0.02));
      expect(stroke.width, lessThan(0.05));
    });

    testWidgets('no model yet: says so, and tries again', (tester) async {
      segmenter.fail = const SegmenterException(SegmenterFailure.unavailable);
      await open(tester);
      await tap(tester, find.text('Depth'));
      expect(find.textContaining('small download'), findsOneWidget);
      segmenter.fail = null;
      await tap(tester, find.text('Try again'));
      expect(find.bySemanticsLabel('Behind you'), findsOneWidget);
    });
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('the panels fit a small phone in ${locale.languageCode}', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final mask = maskOf(const Rect.fromLTRB(0.4, 0, 0.6, 1));
      for (final cutOut in <AsyncValue<ui.Image?>>[
        AsyncData(mask),
        const AsyncData(null),
        const AsyncLoading(),
        const AsyncError(
          SegmenterException(SegmenterFailure.unavailable),
          StackTrace.empty,
        ),
      ]) {
        for (final panel in [
          DepthPanel(
            draft: _draft(),
            cutOut: cutOut,
            isPro: false,
            preview: (_) => const ColoredBox(color: Color(0xFF557799)),
            onMode: (_) {},
            onColourPop: (_) {},
            onTouchUp: () {},
            onOtherPhoto: () {},
            onRetry: () {},
            onClose: () {},
          ),
          LayerPanel(
            layer: StickerLayer.through,
            isRoute: true,
            cutOut: cutOut,
            isPro: false,
            onLayer: (_) {},
            onPaint: () {},
            onOtherPhoto: () {},
            onRetry: () {},
            onClose: () {},
          ),
        ]) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: baseOverrides(),
              child: MaterialApp(
                theme: AppTheme.dark,
                locale: locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(body: panel),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(
            tester.getSize(find.byWidget(panel)).height,
            lessThan(330),
            reason: 'leaves room for the picture',
          );
        }
      }
    });
  }
}
