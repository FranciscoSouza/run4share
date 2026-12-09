// Renders themes on a light wall and a dark road in every surface look
// (phase 31), for a visual check. Not part of the suite:
// flutter test tool/preview/surface_preview_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/editor/surface.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/stickers/data_sticker_views.dart';
import 'package:run4share/l10n/app_localizations.dart';

import 'theme_preview_test.dart' show loadPreviewFonts;

void main() {
  testWidgets('render the surfaces', (tester) async {
    await tester.runAsync(loadPreviewFonts);
    await initializeDateFormatting();
    final out =
        Directory(Platform.environment['PREVIEW_DIR'] ?? 'build/preview')
          ..createSync(recursive: true);
    final data = stickerDataFor(
      sampleActivity,
      ActivityFormat(
        l10n: lookupAppLocalizations(const Locale('en')),
        locale: 'en',
        units: Units.km,
      ),
    );
    const ids = ['big-distance', 'vertical-stack', 'poster', 'race-bib'];
    final themes = [
      for (final t in stickerThemes)
        if (ids.contains(t.id) || t.layout == StickerLayout.poster) t,
    ];
    const cell = Size(300, 300);
    tester.view
      ..physicalSize = Size(cell.width * themes.length, cell.height * 4)
      ..devicePixelRatio = 1;
    final key = GlobalKey();
    Widget canvas(StickerTheme theme, SurfaceLook look, {required bool dark}) {
      final surface = StickerSurface(look: look, tilt: -6, turn: 8);
      return SizedBox.fromSize(
        size: cell,
        child: StoryCanvas(
          format: ShareFormat.square,
          watermark: false,
          background: CustomPaint(painter: _Wall(dark: dark)),
          theme: theme,
          data: data,
          placement: StickerPlacement(
            center: const Offset(0.5, 0.36),
            scale: 0.9,
            surface: surface,
          ),
          extras: [
            CanvasItem(
              id: 1,
              placement: StickerPlacement(
                center: const Offset(0.5, 0.8),
                scale: 0.4,
                surface: surface,
              ),
              child: RouteSticker(
                polyline: '_p~iF~ps|U_ulLnnqC_mqNvxq`@',
                style: RouteStyle.neon,
                colour:
                    (surfaceColour(surface, null) ?? StickerColour.green).color,
              ),
            ),
          ],
        ),
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: key,
          child: Column(
            children: [
              for (final (look, dark) in [
                (SurfaceLook.sticker, false),
                (SurfaceLook.painted, false),
                (SurfaceLook.sticker, true),
                (SurfaceLook.light, true),
              ])
                Row(
                  children: [
                    for (final t in themes) canvas(t, look, dark: dark),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${out.path}/surfaces.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}

/// Light bricks with a shadow across them, or speckled asphalt.
class _Wall extends CustomPainter {
  const _Wall({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(3);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = dark ? const Color(0xFF34363A) : const Color(0xFFB9A78F),
    );
    if (dark) {
      for (var i = 0; i < 9000; i++) {
        final v = random.nextInt(110);
        canvas.drawCircle(
          Offset(
            random.nextDouble() * size.width,
            random.nextDouble() * size.height,
          ),
          0.4 + random.nextDouble(),
          Paint()..color = Color.fromARGB(150, v, v, v + 4),
        );
      }
      return;
    }
    for (var row = 0; row * 16 < size.height; row++) {
      for (var x = row.isOdd ? -20.0 : 0.0; x < size.width; x += 40) {
        canvas.drawRect(
          Rect.fromLTWH(x + 1, row * 16 + 1, 38, 14),
          Paint()
            ..color = Color.lerp(
              const Color(0xFFE6D6BF),
              const Color(0xFFCDB393),
              random.nextDouble(),
            )!,
        );
      }
    }
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.55, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width * 0.8, size.height)
        ..close(),
      Paint()..color = const Color(0x66201810),
    );
  }

  @override
  bool shouldRepaint(_Wall oldDelegate) => oldDelegate.dark != dark;
}
