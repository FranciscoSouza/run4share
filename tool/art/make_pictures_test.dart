// Draws the approved pet and gear pictures as 1080 x 1920 PNGs (OUT), without
// stickers: flutter test tool/art/make_pictures_test.dart
// Then `sips -s format jpeg -s formatOptions 88` into assets/templates/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/video/scene_canvas.dart';

import 'pictures.dart';

void main() {
  test('draw the pictures', () async {
    final out = Directory(Platform.environment['OUT'] ?? 'build/preview')
      ..createSync(recursive: true);
    for (final (:template, :paint) in draftPictures) {
      if (templateById(template.id) == null) continue;
      final recorder = ui.PictureRecorder();
      paint(SceneCanvas(ui.Canvas(recorder)..scale(3)));
      final image = await recorder.endRecording().toImage(1080, 1920);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${out.path}/${template.id}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }
  });
}
