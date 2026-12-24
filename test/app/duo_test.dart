// Every screen in every shape of an iPhone Duo: nothing overflows, and
// the parts that change places are where the design has them.
// DUO_DIR=<folder> also writes a picture of each, with the real fonts;
// DUO_LANGS (en,de), DUO_SHAPES, DUO_ONLY (a part of a screen's name).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/app.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/hinge.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/photos/template_pictures.dart';
import 'package:run4share/features/recap/recap.dart';
import 'package:run4share/features/templates/template_preview_screen.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/video/own_video.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/shared/widgets/side_rail.dart';

import '../../tool/preview/theme_preview_test.dart' show loadPreviewFonts;
import '../helpers/pump_app.dart';
import '../photos/fake_photo_library.dart';
import '../photos/photo_flow_test.dart' show settle;
import '../video/fake_video_exporter.dart';

/// The sizes and edges the iPhone Duo simulator reports (iOS 27.2).
const Map<String, (Size, EdgeInsets)> _shapes = {
  'wide': (Size(951, 669), EdgeInsets.only(right: 84, bottom: 34)),
  'closed': (Size(466, 678), EdgeInsets.only(right: 84, bottom: 34)),
  'tall': (Size(669, 951), EdgeInsets.only(top: 62, bottom: 34)),
};

final Map<String, String> _env = Platform.environment;

const _crop = Rect.fromLTWH(0, 0, 1, 1);

void main() {
  test('the shape comes from the size, on iPhones only', () {
    WindowShape of(double w, double h, [TargetPlatform? platform]) =>
        windowShapeFor(Size(w, h), platform ?? TargetPlatform.iOS);
    expect(of(951, 669), WindowShape.wide);
    expect(of(669, 951), WindowShape.tall);
    expect(of(466, 678), WindowShape.closed);
    // Every ordinary iPhone, the SE to the Pro Max.
    for (final (w, h) in [(375.0, 667.0), (393.0, 852.0), (440.0, 956.0)]) {
      expect(of(w, h), WindowShape.phone);
    }
    expect(of(951, 669, TargetPlatform.android), WindowShape.phone);
  });

  /// Opens the app with workouts and one creation, as [shape].
  Future<ProviderContainer> launch(
    WidgetTester tester,
    String shape,
    String lang, {
    GlobalKey? key,
    Hinge hinge = Hinge.open,
    bool empty = false,
    bool onboardingDone = true,
  }) async {
    final (size, inset) = _shapes[shape]!;
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1
      ..padding = FakeViewPadding(
        top: inset.top,
        right: inset.right,
        bottom: inset.bottom,
      );
    addTearDown(tester.view.reset);
    final db = testDatabase();
    final folder = Directory.systemTemp.createTempSync('duo');
    addTearDown(() => folder.deleteSync(recursive: true));
    if (!empty) {
      await tester.runAsync(() async {
        for (final (i, (sport, name)) in [
          (SportKind.run, 'Morning Run'),
          (SportKind.ride, 'Evening Ride along the river with friends'),
          (SportKind.workout, 'Strength'),
          (SportKind.hike, 'Summit Day'),
          (SportKind.walk, 'Evening Walk'),
        ].indexed) {
          await db.into(db.activities).insert(
                sampleActivityFor(sport, name: name).copyWith(
                  id: i + 1,
                  startLocal: DateTime.utc(2026, 12, 11 - i, 7),
                ),
              );
        }
        final creations = CreationRepository(db, () async => folder);
        for (var i = 0; i < 5; i++) {
          await creations.add(
            png: testPhoto,
            width: 1080,
            height: i.isEven ? 1920 : 1080,
            draft: _draft('template:good-dog'),
            activityName: 'Morning Run',
            stickerOnly: false,
            now: DateTime(2026, 12, 11),
          );
        }
      });
    }
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ProviderScope(
          overrides: [
            ...baseOverrides(
              db: db,
              folder: folder,
              onboardingDone: onboardingDone,
            ),
            hingeProvider.overrideWith((ref) => Stream.value(hinge)),
            videoExporterProvider.overrideWithValue(FakeVideoExporter()),
            photoLibraryProvider.overrideWithValue(
              WithTemplatePictures(FakePhotoLibrary()),
            ),
          ],
          child: App(locale: Locale(lang)),
        ),
      ),
    );
    await settle(tester);
    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  }

  void go(ProviderContainer container, String route) =>
      container.read(routerProvider).push(route).ignore();

  final dir = _env['DUO_DIR'];
  for (final lang in (_env['DUO_LANGS'] ?? 'en,de').split(',')) {
    for (final shape
        in _env['DUO_SHAPES']?.split(',') ?? _shapes.keys.toList()) {
      for (final (name, :route, :before, :taps) in _screens) {
        if (!name.contains(_env['DUO_ONLY'] ?? '')) continue;
        testWidgets(
          '$name, $shape, $lang',
          (tester) async {
            if (dir != null) await tester.runAsync(loadPreviewFonts);
            final key = GlobalKey();
            final container = await launch(
              tester,
              shape,
              lang,
              key: key,
              empty: name.startsWith('first'),
              onboardingDone: !name.startsWith('welcome'),
              hinge: name.contains('laptop') ? Hinge.half : Hinge.open,
            );
            if (before != null) await tester.runAsync(() => before(container));
            if (route != null) go(container, route);
            await settle(tester);
            for (final icon in taps) {
              final found = find.byIcon(icon);
              if (found.evaluate().isEmpty) continue;
              await tester.tap(found.last);
              await settle(tester);
            }
            final page = RegExp(r'welcome (\d)').firstMatch(name)?.group(1);
            for (var i = 1; i < int.parse(page ?? '1'); i++) {
              await tester.tap(find.byType(FilledButton));
              await settle(tester);
            }
            expect(tester.takeException(), isNull);
            if (dir != null) {
              await tester.runAsync(() async {
                final image = await (key.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage();
                final png =
                    await image.toByteData(format: ui.ImageByteFormat.png);
                Directory(dir).createSync(recursive: true);
                File('$dir/$shape-$lang-${name.replaceAll(' ', '-')}.png')
                    .writeAsBytesSync(png!.buffer.asUint8List());
              });
            }
          },
          variant: TargetPlatformVariant.only(TargetPlatform.iOS),
        );
      }
    }
  }

  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  testWidgets(
    'the rail is in the strip beside the clock, never the page',
    (tester) async {
      for (final shape in ['wide', 'closed']) {
        await launch(tester, shape, 'en');
        final (size, inset) = _shapes[shape]!;
        expect(
          tester.getRect(find.byType(SideRail)).left,
          size.width - inset.right,
        );
        // Every button clear of the clock and the camera.
        for (final button in find.byType(RailButton).evaluate()) {
          expect(
            tester.getRect(find.byWidget(button.widget)).top,
            greaterThanOrEqualTo(100),
          );
        }
        await tester.pumpWidget(const SizedBox());
      }
      await launch(tester, 'tall', 'en');
      expect(find.byType(SideRail), findsNothing);
    },
    variant: ios,
  );

  testWidgets(
    'the editor: picture before the fold, controls after it',
    (tester) async {
      final container = await launch(tester, 'wide', 'en');
      container
          .read(creationDraftProvider.notifier)
          .set(_draft('template:good-dog'));
      go(container, AppRoutes.editor);
      await settle(tester);
      expect(
        // The editor's, not a theme's thumbnail.
        find
            .byType(StoryCanvas)
            .evaluate()
            .map((e) => tester.getRect(find.byWidget(e.widget)))
            .reduce((a, b) => a.width > b.width ? a : b)
            .right,
        lessThanOrEqualTo(951 / 2),
      );
      expect(
        tester.getRect(find.byIcon(AppIcons.text).last).left,
        greaterThanOrEqualTo(951 / 2),
      );
    },
    variant: ios,
  );

  testWidgets(
    'opening and closing keeps the page and the work on it',
    (tester) async {
      final container = await launch(tester, 'closed', 'en');
      container
          .read(creationDraftProvider.notifier)
          .set(_draft('template:good-dog'));
      go(container, AppRoutes.editor);
      await settle(tester);
      final before = container.read(creationDraftProvider);
      for (final shape in ['wide', 'tall', 'closed']) {
        final (size, inset) = _shapes[shape]!;
        tester.view
          ..physicalSize = size
          ..padding = FakeViewPadding(
            top: inset.top,
            right: inset.right,
            bottom: inset.bottom,
          );
        await settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.byType(StoryCanvas), findsWidgets);
        expect(container.read(creationDraftProvider), same(before));
      }
    },
    variant: ios,
  );

  testWidgets(
    'Templates, wide: a tap shows the template beside the list',
    (tester) async {
      final container = await launch(tester, 'wide', 'en');
      go(container, AppRoutes.templates);
      await settle(tester);
      await tester.tap(find.text('Still').last);
      await settle(tester);
      expect(find.byType(TemplatePreviewScreen), findsOneWidget);
    },
    variant: ios,
  );
}

CreationDraft _draft(String photoId) => CreationDraft(
      activityId: 1,
      photoId: photoId,
      format: ShareFormat.story,
      crop: _crop,
      themeId: 'big-distance',
      sticker: const StickerPlacement(center: Offset(0.5, 0.3)),
    );

Future<void> _edit(ProviderContainer c) async =>
    c.read(creationDraftProvider.notifier).set(_draft('photo:test'));

Future<void> _editScene(ProviderContainer c) async =>
    c.read(creationDraftProvider.notifier).set(_draft('video:rio-sunrise'));

Future<void> _map(ProviderContainer c) async =>
    c.read(mapVideoProvider.notifier).video =
        MapVideo(activityId: 1, photoId: mapColours[1].photoId);

Future<void> _recap(ProviderContainer c) async =>
    c.read(recapProvider.notifier).recap =
        Recap(until: DateTime(2026, 12, 12), photoId: mapColours[1].photoId);

Future<void> _clip(ProviderContainer c) async {
  final video = c.read(ownVideoProvider.notifier);
  await video.open(1, 'a.mov');
  video.addFirst({VideoStat.distance, VideoStat.time, VideoStat.route});
}

typedef _Screen = (
  String, {
  String? route,
  Future<void> Function(ProviderContainer)? before,
  List<IconData> taps,
});

_Screen _s(
  String name,
  String? route, {
  Future<void> Function(ProviderContainer)? before,
  List<IconData> taps = const [],
}) =>
    (name, route: route, before: before, taps: taps);

final _screens = <_Screen>[
  for (var i = 1; i <= 5; i++) _s('welcome $i', null),
  _s('first home', null),
  _s('first create', AppRoutes.create()),
  _s('home', null),
  _s('creations', null, taps: [AppIcons.grid]),
  _s('creation', AppRoutes.creation(1)),
  _s('create', AppRoutes.create(activityId: 1)),
  _s('templates', AppRoutes.templates),
  _s('template', AppRoutes.template('good-dog')),
  _s('video template', AppRoutes.video('rio-sunrise', activityId: 1)),
  _s('template activity', AppRoutes.templateActivity('good-dog')),
  _s('crop', AppRoutes.cropPicked(1, 'photo:test')),
  _s('editor', AppRoutes.editor, before: _edit),
  _s('editor laptop', AppRoutes.editor, before: _edit),
  for (final (name, icon) in [
    ('stickers', AppIcons.text),
    ('data', AppIcons.chart),
    ('photo', AppIcons.image),
    ('motion', AppIcons.motion),
    ('depth', AppIcons.depth),
  ])
    _s('editor $name', AppRoutes.editor, before: _edit, taps: [icon]),
  _s('editor scene', AppRoutes.editor, before: _editScene),
  _s('touch up', AppRoutes.touchUp, before: _edit),
  _s('share', AppRoutes.share, before: _edit),
  _s('video share', AppRoutes.videoShare, before: _editScene),
  _s('saved', AppRoutes.saved(1)),
  _s('own video moment', AppRoutes.ownVideoMoment, before: _clip),
  _s('own video stats', AppRoutes.ownVideoStats, before: _clip),
  _s('own video finish', AppRoutes.ownVideoFinish, before: _clip),
  _s('route', AppRoutes.routeBackground(1)),
  _s('map setup', AppRoutes.mapVideo, before: _map),
  _s('map share', AppRoutes.mapVideoShare, before: _map),
  _s('recap', AppRoutes.recap),
  _s('recap share', AppRoutes.recapShare, before: _recap),
  _s('map activity', AppRoutes.mapVideoActivity),
  _s('settings', AppRoutes.settings),
  _s('form', AppRoutes.newActivity),
  _s('connect', AppRoutes.connectStrava),
  _s('pro', AppRoutes.pro),
  _s('invite', AppRoutes.invite),
];
