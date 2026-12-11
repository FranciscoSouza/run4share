// Renders the map video's screens to PNGs with the real fonts. Not part of
// the suite: flutter test tool/preview/map_screens_preview_test.dart
// PREVIEW_LANG (en), PREVIEW_WIDTH (390), PREVIEW_HEIGHT (844),
// PREVIEW_DIR (build/preview).
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/app.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/photos/template_pictures.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/templates/template_samples.dart';

import '../../test/helpers/pump_app.dart';
import '../../test/photos/fake_photo_library.dart';
import '../../test/photos/photo_flow_test.dart' show settle;
import '../../test/photos/strava_photos_test.dart' show withPhotos;
import 'theme_preview_test.dart' show loadPreviewFonts;

void main() {
  testWidgets("render the map video's screens", (tester) async {
    await tester.runAsync(loadPreviewFonts);
    final env = Platform.environment;
    final lang = env['PREVIEW_LANG'] ?? 'en';
    final out = Directory(env['PREVIEW_DIR'] ?? 'build/preview')
      ..createSync(recursive: true);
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
            ),
      ]);
      id = (await repo.watchAll().first).single.id;
      await (db.update(db.activities)..where((a) => a.id.equals(id))).write(
        ActivitiesCompanion(
          splitsJson: Value(sample.splitsJson),
          streamsJson: Value(sample.streamsJson),
        ),
      );
    });
    final key = GlobalKey();
    tester.view
      ..physicalSize = Size(
        double.parse(env['PREVIEW_WIDTH'] ?? '390'),
        double.parse(env['PREVIEW_HEIGHT'] ?? '844'),
      )
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ProviderScope(
          overrides: [
            ...baseOverrides(
                db: db, routePrivacy: const RoutePrivacy(asked: true)),
            photoLibraryProvider.overrideWithValue(
              WithTemplatePictures(FakePhotoLibrary()),
            ),
          ],
          child: App(locale: Locale(lang)),
        ),
      ),
    );
    await settle(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    final router = container.read(routerProvider);

    Future<void> shot(String name) async {
      await settle(tester);
      await tester.runAsync(() async {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${out.path}/map-$lang-$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    unawaited(router.push(AppRoutes.templates));
    await shot('0-templates');
    unawaited(router.push(AppRoutes.routeBackground(id)));
    await shot('1-background');
    container.read(mapVideoProvider.notifier).video = MapVideo(
      activityId: id,
      photoId: 'template:good-dog',
      layout: MapLayout.big,
    );
    unawaited(router.push(AppRoutes.mapVideo));
    await shot('2-setup');
    unawaited(router.push(AppRoutes.mapVideoShare));
    await shot('3-share');
  });
}
