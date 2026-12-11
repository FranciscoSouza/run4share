// Renders phase 33's screens (route privacy, its first-use sheet, the Pro
// screen, the editor's Undo and Redo) to PNGs with the real fonts. Not part
// of the suite: flutter test tool/preview/privacy_preview_test.dart
// PREVIEW_LANG (en), PREVIEW_WIDTH (390), PREVIEW_DIR (build/preview).
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/app.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/privacy/route_privacy.dart';

import '../../test/helpers/pump_app.dart';
import '../../test/photos/fake_photo_library.dart';
import '../../test/photos/photo_flow_test.dart' show settle;
import '../../test/photos/strava_photos_test.dart' show withPhotos;
import 'theme_preview_test.dart' show loadPreviewFonts;

void main() {
  testWidgets('render the privacy screens', (tester) async {
    await tester.runAsync(loadPreviewFonts);
    final env = Platform.environment;
    final lang = env['PREVIEW_LANG'] ?? 'en';
    final out = Directory(env['PREVIEW_DIR'] ?? 'build/preview')
      ..createSync(recursive: true);
    final db = testDatabase();
    late int id;
    await tester.runAsync(() async {
      final repo = ActivityRepository(db);
      await repo.upsertStrava(withPhotos(1));
      id = (await repo.watchAll().first).single.id;
    });
    final key = GlobalKey();
    tester.view
      ..physicalSize = Size(double.parse(env['PREVIEW_WIDTH'] ?? '390'), 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ProviderScope(
          overrides: [
            ...baseOverrides(db: db, routePrivacy: const RoutePrivacy()),
            photoLibraryProvider.overrideWithValue(FakePhotoLibrary()),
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
        File('${out.path}/privacy-$lang-$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    unawaited(router.push(AppRoutes.routeBackground(id)));
    await shot('1-sheet');
    await tester.runAsync(
      () => container.read(routePrivacyProvider.notifier).setHidden(hide: true),
    );
    router.pop();
    await shot('2-background');
    router.go(AppRoutes.activities);
    unawaited(router.push(AppRoutes.settings));
    await settle(tester);
    await tester.drag(find.byType(ListView).last, const Offset(0, -520));
    await shot('3-settings');
    unawaited(router.push(AppRoutes.pro));
    await shot('4-pro');
  });
}
