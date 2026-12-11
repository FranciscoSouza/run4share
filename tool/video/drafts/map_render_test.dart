// Renders the map video's looks (OUT): a sheet, or with ONLY=<id> raw
// 540 x 960 frames for encode.swift.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scenes_pets.dart';

import '../../art/pictures.dart';
import '../../preview/theme_preview_test.dart' show loadPreviewFonts;
import 'scenes_map.dart';

void _dusk(SceneCanvas c) => draftPictures.first.paint(c);

const looks = [
  MapLook(
    id: 'map-daylight',
    layout: MapLayout.side,
    accent: Color(0xFF0077BD),
    ink: Color(0xFF0D2233),
    top: Color(0xFFF4FAFD),
    bottom: Color(0xFFB9DFF2),
  ),
  MapLook(
    id: 'map-picture',
    layout: MapLayout.side,
    accent: Color(0xFFFFC27A),
    ink: Colors.white,
    picture: _dusk,
  ),
  MapLook(
    id: 'map-big',
    layout: MapLayout.big,
    accent: Color(0xFFB9F56A),
    ink: Colors.white,
    top: Color(0xFF0E4A43),
    bottom: Color(0xFF062A27),
  ),
  MapLook(
    id: 'map-big-picture',
    layout: MapLayout.big,
    accent: Color(0xFFFF7A45),
    ink: Colors.white,
    picture: _hills,
    streets: false,
  ),
  MapLook(
    id: 'map-hidden',
    layout: MapLayout.side,
    accent: Color(0xFF0077BD),
    ink: Color(0xFF0D2233),
    top: Color(0xFFF4FAFD),
    bottom: Color(0xFFB9DFF2),
    hidden: true,
  ),
];

void _hills(SceneCanvas c) => savannah(c, 0);

void main() {
  testWidgets(
    'render the map videos',
    (tester) async {
      await tester.runAsync(() async {
        await loadPreviewFonts();
        final env = Platform.environment;
        final out = env['OUT'] ?? 'build/preview';
        if (env['ONLY'] case final only?) {
          final look = looks.firstWhere((l) => l.id == only);
          final file = File('$out/frames.rgba').openSync(mode: FileMode.write);
          for (var i = 0; i < mapVideoLength * 30; i++) {
            final recorder = ui.PictureRecorder();
            final canvas = Canvas(recorder)..scale(1.5);
            paintMapVideo(SceneCanvas(canvas), i / 30, look);
            final picture = recorder.endRecording();
            final image = await picture.toImage(540, 960);
            file.writeFromSync(
              (await image.toByteData())!.buffer.asUint8List(),
            );
            picture.dispose();
            image.dispose();
          }
          file.closeSync();
          return;
        }
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        for (final (x, look) in looks.indexed) {
          for (final (y, t) in const [3.2, 9.6].indexed) {
            canvas
              ..save()
              ..translate(x * 364, y * 644)
              ..clipRect(const Rect.fromLTWH(0, 0, 360, 640));
            paintMapVideo(SceneCanvas(canvas), t, look);
            canvas.restore();
          }
        }
        final image =
            await recorder.endRecording().toImage(looks.length * 364, 1288);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$out/maps.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    },
    timeout: const Timeout(Duration(minutes: 20)),
  );
}
