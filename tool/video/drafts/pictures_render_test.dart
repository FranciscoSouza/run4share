// Renders the draft template pictures, with their stickers, to PNGs (OUT):
// flutter test tool/video/drafts/pictures_render_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../../../test/helpers/pump_app.dart';
import '../../art/pictures.dart';
import '../../preview/theme_preview_test.dart' show loadPreviewFonts;

class _Paint extends CustomPainter {
  const _Paint(this.draw);
  final void Function(SceneCanvas c) draw;
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 360, size.height / 640);
    draw(SceneCanvas(canvas));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Paint old) => false;
}

void main() {
  testWidgets('render the pictures', (tester) async {
    await tester.runAsync(loadPreviewFonts);
    await initializeDateFormatting();
    final out = Directory(Platform.environment['OUT'] ?? 'build/preview')
      ..createSync(recursive: true);
    tester.view
      ..physicalSize = const Size(540, 960)
      ..devicePixelRatio = 1;
    // Onboarding's Depth page: the number behind the dog.
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final c = SceneCanvas(Canvas(recorder)..scale(1.5));
      goodDog(
        c,
        behind: () {
          caption(c, 126, 'KILOMETRES WALKED');
          figure(c, 322, 236, '8.40', x: 178, maxWidth: 344);
        },
      );
      final image = await recorder.endRecording().toImage(540, 960);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${out.path}/pic-depth.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
    final l10n = lookupAppLocalizations(const Locale('en'));
    final format = ActivityFormat(l10n: l10n, locale: 'en', units: Units.km);
    for (final (:template, paint: draw) in draftPictures) {
      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          overrides: baseOverrides(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            debugShowCheckedModeBanner: false,
            home: RepaintBoundary(
              key: key,
              child: Material(
                child: StoryCanvas(
                  format: ShareFormat.story,
                  background: CustomPaint(
                    painter: _Paint(draw),
                    size: Size.infinite,
                  ),
                  theme: template.theme,
                  data: stickerDataFor(
                    sampleActivityFor(
                      template.sport,
                      name: sportName(l10n, template.sport),
                    ),
                    format,
                  ),
                  placement: StickerPlacement(center: template.stickerCenter),
                  style: template.style,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${out.path}/pic-${template.id}.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
  });
}
