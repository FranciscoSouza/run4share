// Renders Home with the Create button, the Create screen for a run and for
// a workout without a route, and Templates. Not part of the suite:
// flutter test tool/preview/create_preview_test.dart
// PREVIEW_LANGS (en), PREVIEW_DIR (build/preview).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/app.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/templates/template_samples.dart';

import '../../test/helpers/pump_app.dart';
import '../../test/photos/photo_flow_test.dart' show settle;
import 'theme_preview_test.dart' show loadPreviewFonts;

void main() {
  final env = Platform.environment;
  for (final lang in (env['PREVIEW_LANGS'] ?? 'en').split(',')) {
    testWidgets('render Create $lang', (tester) async {
      await tester.runAsync(loadPreviewFonts);
      tester.view
        ..physicalSize = phoneSize
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = testDatabase();
      await tester.runAsync(() async {
        for (final (i, (sport, name)) in [
          (SportKind.run, 'Morning Run'),
          (SportKind.workout, 'Strength'),
        ].indexed) {
          await db.into(db.activities).insert(
                sampleActivityFor(sport, name: name).copyWith(
                  id: i + 1,
                  startLocal: DateTime.utc(2026, 12, 11 - i, 7),
                ),
              );
        }
      });
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: baseOverrides(db: db),
            child: App(locale: Locale(lang)),
          ),
        ),
      );
      await settle(tester);
      // Pictures are only there once decoded.
      await tester.runAsync(() async {
        for (final t in storyTemplates) {
          if (t.photo case final photo?) {
            await precacheImage(
              ResizeImage(AssetImage(photo), width: 200),
              tester.element(find.byType(App)),
            );
          }
        }
      });
      Future<void> shot(String name) async {
        await settle(tester, rounds: 20);
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          final out = Directory(env['PREVIEW_DIR'] ?? 'build/preview')
            ..createSync(recursive: true);
          File('${out.path}/create-$lang-$name.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      final router = ProviderScope.containerOf(
        tester.element(find.byType(Navigator).first),
      ).read(routerProvider);
      await shot('1-home');
      for (final (name, route) in [
        ('2-run', AppRoutes.create(activityId: 1)),
        ('3-strength', AppRoutes.create(activityId: 2)),
        ('4-templates', AppRoutes.templatesFor(1)),
      ]) {
        router.push(route).ignore();
        await shot(name);
        router.pop();
      }
    });
  }
}
