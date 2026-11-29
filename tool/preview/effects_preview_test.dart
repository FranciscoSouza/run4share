// Renders one picture in every photo effect, side by side, for a visual
// check (phase 26). Not part of the suite:
// flutter test tool/preview/effects_preview_test.dart
// PREVIEW_PHOTO=<path to a JPG> to use your own photo.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/photo_effect.dart';

void main() {
  testWidgets('render the effects', (tester) async {
    final path = Platform.environment['PREVIEW_PHOTO'] ??
        'assets/templates/coast-walk.jpg';
    final out =
        Directory(Platform.environment['PREVIEW_DIR'] ?? 'build/preview')
          ..createSync(recursive: true);
    final bytes = File(path).readAsBytesSync();
    late ui.Image image;
    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 300);
      image = (await codec.getNextFrame()).image;
    });
    const width = 300.0;
    final height = width * image.height / image.width;
    tester.view
      ..physicalSize = Size(width * PhotoEffect.values.length, height)
      ..devicePixelRatio = 1;
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: Row(
          textDirection: TextDirection.ltr,
          children: [
            for (final effect in PhotoEffect.values)
              SizedBox(
                width: width,
                height: height,
                child: withPhotoEffect(effect, RawImage(image: image)),
              ),
          ],
        ),
      ),
    );
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final shot = await boundary.toImage();
      final png = await shot.toByteData(format: ui.ImageByteFormat.png);
      File('${out.path}/effects.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
