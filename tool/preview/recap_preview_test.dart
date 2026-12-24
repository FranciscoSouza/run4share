// Renders the recap to PNGs with the real fonts. Not part of the suite:
// flutter test tool/preview/recap_preview_test.dart
// PREVIEW_LANG (en), PREVIEW_DAYS (60; 1-31 is this month's, 365 a year),
// PREVIEW_SPORT (run), PREVIEW_DIR (build/preview). Then the screens.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/app.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/recap/recap.dart';
import 'package:run4share/features/recap/recap_data.dart';
import 'package:run4share/features/recap/recap_scene.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../../test/helpers/pump_app.dart';
import '../../test/photos/photo_flow_test.dart' show settle;
import '../../test/recap/recap_samples.dart';
import 'theme_preview_test.dart' show loadPreviewFonts;

void main() {
  final env = Platform.environment;
  final lang = env['PREVIEW_LANG'] ?? 'en';
  final days = int.parse(env['PREVIEW_DAYS'] ?? '60');
  final sport = SportKind.values.byName(env['PREVIEW_SPORT'] ?? 'run');
  final out = Directory(env['PREVIEW_DIR'] ?? 'build/preview')
    ..createSync(recursive: true);
  final until = DateTime(2026, 12, 24, 10);
  final all = recapSamples(days ~/ 2, until: until, every: 2, sport: sport);
  final period = switch (days) {
    < 30 => RecapPeriod.month,
    30 => RecapPeriod.days30,
    <= 60 => RecapPeriod.days60,
    <= 90 => RecapPeriod.days90,
    _ => RecapPeriod.year,
  };

  testWidgets('every style, at five moments', (tester) async {
    await tester.runAsync(() async {
      await loadPreviewFonts();
      await initializeDateFormatting();
      final recap = Recap(
        until: until,
        period: period,
        photoId: mapColours.first.photoId,
      );
      final data = RecapData.of(recap, all, const RoutePrivacy());
      final scene = RecapScene(
        data,
        ActivityFormat(
          l10n: lookupAppLocalizations(Locale(lang)),
          locale: lang,
          units: Units.km,
        ),
      );
      const w = 270.0;
      const h = 480.0;
      final moments = [1.2, 3.4, 5.6, 7.5, 9.7];
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (final (row, style) in RecapStyle.values.indexed) {
        for (final (column, t) in moments.indexed) {
          canvas
            ..save()
            ..translate(column * (w + 8), row * (h + 8))
            ..clipRect(const Rect.fromLTWH(0, 0, w, h));
          scene.paint(
            canvas,
            const Size(w, h),
            t,
            recap.copyWith(
              style: style,
              photoId: mapColours[row % mapColours.length].photoId,
            ),
          );
          canvas.restore();
        }
      }
      final image = await recorder.endRecording().toImage(
            (moments.length * (w + 8)).round(),
            (RecapStyle.values.length * (h + 8)).round(),
          );
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${out.path}/recap-$lang-$days-${sport.name}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  });

  testWidgets('the screens', (tester) async {
    await tester.runAsync(loadPreviewFonts);
    final db = testDatabase();
    await tester.runAsync(() async {
      for (final a in all) {
        await db.into(db.activities).insert(a);
      }
    });
    final key = GlobalKey();
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ProviderScope(
          overrides: [
            ...baseOverrides(db: db),
            clockProvider.overrideWithValue(() => until),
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
    for (final (name, route) in [
      ('0-home', null),
      ('1-create', AppRoutes.create(activityId: 1)),
      ('2-recap', AppRoutes.recap),
      ('3-share', AppRoutes.recapShare),
    ]) {
      if (route != null) unawaited(router.push(route));
      await settle(tester);
      await tester.runAsync(() async {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${out.path}/recap-$lang-$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
  });
}
