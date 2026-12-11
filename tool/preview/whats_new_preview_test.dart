// Renders Home with the "What's new" card. Not part of the suite:
// flutter test tool/preview/whats_new_preview_test.dart
// PREVIEW_LANGS (en), PREVIEW_DIR (build/preview).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/app.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/news/whats_new.dart';

import '../../test/helpers/pump_app.dart';
import '../../test/photos/photo_flow_test.dart' show settle;
import 'theme_preview_test.dart' show loadPreviewFonts;

void main() {
  final env = Platform.environment;
  for (final lang in (env['PREVIEW_LANGS'] ?? 'en').split(',')) {
    testWidgets("render What's new $lang", (tester) async {
      await tester.runAsync(loadPreviewFonts);
      tester.view
        ..physicalSize = phoneSize
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: [
              ...baseOverrides(),
              whatsNewAtLaunchProvider.overrideWithValue(true),
            ],
            child: App(locale: Locale(lang)),
          ),
        ),
      );
      await settle(tester);
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        final out = Directory(env['PREVIEW_DIR'] ?? 'build/preview')
          ..createSync(recursive: true);
        File('${out.path}/whats-new-$lang.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
