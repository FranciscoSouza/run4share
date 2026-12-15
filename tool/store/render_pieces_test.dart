// Renders the pieces of the store screenshots from the app itself: every
// template, the map video and the screens, with the real fonts. Not part of
// the suite: PIECES_DIR=<folder> flutter test tool/store/render_pieces_test.dart
// PIECES_LANG (en). tool/store/make_store_set.py puts them together.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/app.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/map_video/map_scene.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/photos/template_pictures.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/templates/template_canvas.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/app_localizations.dart';
import 'package:run4share/shared/widgets/grouped_list.dart';

import '../../test/helpers/pump_app.dart';
import '../../test/photos/fake_photo_library.dart';
import '../../test/photos/photo_flow_test.dart' show settle;
import '../../test/photos/strava_photos_test.dart' show withPhotos;
import '../preview/theme_preview_test.dart' show loadPreviewFonts;

final Map<String, String> _env = Platform.environment;
final String _lang = _env['PIECES_LANG'] ?? 'en';
final Directory _out = Directory(_env['PIECES_DIR'] ?? 'build/store')
  ..createSync(recursive: true);

Future<void> _save(ui.Image image, String name) async {
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File('${_out.path}/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  const size = Size(720, 1280);
  final format = ActivityFormat(
    l10n: lookupAppLocalizations(Locale(_lang)),
    locale: _lang,
    units: Units.km,
  );

  testWidgets('video templates and maps', (tester) async {
    await tester.runAsync(() async {
      await loadPreviewFonts();
      await initializeDateFormatting();
      Future<void> draw(String name, void Function(Canvas) paint) async {
        final recorder = ui.PictureRecorder();
        paint(Canvas(recorder));
        await _save(await recorder.endRecording().toImage(720, 1280), name);
      }

      for (final t in videoTemplates) {
        final stats = SceneStats.of(
          sampleActivityFor(t.sport, name: 'Sample'),
          format,
        );
        await draw(
          'v-${t.id}',
          (c) => paintVideoTemplate(c, size, t, 3.4, stats, watermark: false),
        );
      }
      final activity = sampleActivityFor(SportKind.run, name: 'Morning Run');
      for (final hidden in [false, true]) {
        final scene = MapScene.of(
          activity,
          format,
          hidden
              ? const RoutePrivacy(hide: true, angle: 1)
              : const RoutePrivacy(),
        )!;
        for (final layout in MapLayout.values) {
          for (final (i, colour) in mapColours.indexed) {
            final video = MapVideo(
              activityId: 1,
              photoId: colour.photoId,
              layout: layout,
            );
            for (final t in [3.2, 6.5, 9.5]) {
              await draw(
                'm-${hidden ? 'hidden' : 'full'}-${layout.name}-$i-$t',
                (c) => scene.paint(c, size, t, video),
              );
            }
          }
        }
      }
      File('${_out.path}/counts.txt').writeAsStringSync(
        'videos ${videoTemplates.length}\npictures ${storyTemplates.length}\n',
      );
    });
  });

  testWidgets('picture templates', (tester) async {
    await tester.runAsync(loadPreviewFonts);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    for (final t in storyTemplates) {
      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(t.id),
          overrides: baseOverrides(),
          child: MaterialApp(
            locale: Locale(_lang),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RepaintBoundary(
              key: key,
              child: TemplateCanvas(template: t, watermark: false),
            ),
          ),
        ),
      );
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pump();
      }
      await tester.runAsync(() async {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await _save(await box.toImage(pixelRatio: 2), 'p-${t.id}');
      });
    }
  });

  testWidgets('screens', (tester) async {
    await tester.runAsync(loadPreviewFonts);
    final db = testDatabase();
    late int id;
    await tester.runAsync(() async {
      final repo = ActivityRepository(db);
      final sample = sampleActivityFor(SportKind.run, name: 'x');
      await repo.upsertStrava([
        withPhotos(1).single.copyWith(
              name: 'Morning Run',
              polyline: sample.polyline,
              distance: 10020,
              movingTime: 2816,
              averageHeartrate: 152,
              totalPhotoCount: 0,
            ),
      ]);
      id = (await repo.watchAll().first).single.id;
      await (db.update(db.activities)..where((a) => a.id.equals(id))).write(
        ActivitiesCompanion(
          splitsJson: Value(sample.splitsJson),
          streamsJson: Value(sample.streamsJson),
        ),
      );
      for (final (i, (sport, name)) in [
        (SportKind.ride, 'Sunday Ride'),
        (SportKind.hike, 'Summit Day'),
        (SportKind.workout, 'Strength'),
      ].indexed) {
        await db.into(db.activities).insert(
              sampleActivityFor(sport, name: name).copyWith(
                id: id + i + 1,
                source: ActivitySource.strava,
                startLocal: DateTime.utc(2026, 11, 8 - i * 2, 8),
              ),
            );
      }
    });
    final key = GlobalKey();
    tester.view
      ..physicalSize = const Size(1320, 2868)
      ..devicePixelRatio = 3
      ..padding = const FakeViewPadding(top: 186, bottom: 102)
      ..viewPadding = const FakeViewPadding(top: 186, bottom: 102);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ProviderScope(
          overrides: [
            ...baseOverrides(
              db: db,
              routePrivacy: const RoutePrivacy(asked: true, hide: true),
            ),
            photoLibraryProvider
                .overrideWithValue(WithTemplatePictures(FakePhotoLibrary())),
          ],
          child: App(locale: Locale(_lang)),
        ),
      ),
    );
    await settle(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    final router = container.read(routerProvider);
    await tester.runAsync(() async {
      for (final t in storyTemplates) {
        if (t.photo case final photo?) {
          final context = tester.element(find.byType(App));
          for (final w in [200, 300, 400, 600]) {
            await precacheImage(
              ResizeImage(AssetImage(photo), width: w),
              context,
            );
          }
        }
      }
    });

    Future<void> shot(String name) async {
      await settle(tester, rounds: 20);
      await tester.runAsync(() async {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await _save(await box.toImage(pixelRatio: 3), 's-$name');
      });
    }

    await shot('home');
    for (final (name, route) in [
      ('create', AppRoutes.create(activityId: id)),
      ('templates', AppRoutes.templates),
      ('connect', AppRoutes.connectStrava),
      ('background', AppRoutes.routeBackground(id)),
    ]) {
      unawaited(router.push(route));
      await shot(name);
      router.pop();
      await settle(tester);
    }
    container.read(mapVideoProvider.notifier).video = MapVideo(
      activityId: id,
      photoId: mapColours[1].photoId,
      layout: MapLayout.big,
    );
    unawaited(router.push(AppRoutes.mapVideo));
    await shot('map');
    router.pop();
    await settle(tester);
    unawaited(router.push(AppRoutes.settings));
    await settle(tester);
    // The privacy switch's row alone, as high as its language needs.
    final title = lookupAppLocalizations(Locale(_lang)).routeHideTitle;
    final row = find.ancestor(
      of: find.text(title),
      matching: find.byType(GroupedListTile),
    );
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
    await settle(tester, rounds: 20);
    await tester.runAsync(() async {
      final box =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final whole = await box.toImage(pixelRatio: 3);
      final at = tester.getRect(row);
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
          .drawImage(whole, Offset(-at.left * 3, -at.top * 3), Paint());
      await _save(
        await recorder
            .endRecording()
            .toImage((at.width * 3).round(), (at.height * 3).round()),
        's-privacy-row',
      );
    });
  });
}
