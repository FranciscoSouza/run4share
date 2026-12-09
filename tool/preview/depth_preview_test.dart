// Renders the editor with Depth (phase 32): the panel in each mode, Colour
// pop, one sticker's layer, Touch up and a photo with nobody in it, on a
// drawn runner. Not part of the suite:
// flutter test tool/preview/depth_preview_test.dart
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/app.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/depth/depth.dart';
import 'package:run4share/features/depth/subject_segmenter.dart';
import 'package:run4share/features/editor/sticker_view.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/stickers/data_sticker_views.dart';

import '../../test/helpers/pump_app.dart';
import '../../test/photos/fake_photo_library.dart';
import '../../test/photos/photo_flow_test.dart' show settle;
import 'theme_preview_test.dart' show loadPreviewFonts;

const _size = Size(1080, 1920);
const IconData _depthIcon = AppIcons.depth;
const _ring =
    r'''_}kyH~oRcD}Oq@mQ~AcQrFiNfJ{IfLuDnLe@hKn@zIbAzH\zH]zIcAhKo@nLd@fLtDfJzIrFhN~AbQq@lQcD|O_FjMaF~J_E|IsCjJ_C~KuCtMsEfNkHpL_KlHsLjBsLkB_KmHkHqLsEgNuCuM_C_LsCkJ_E}IaF_K_FkM''';

ui.Image _draw(void Function(Canvas canvas) paint) {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder)..scale(4));
  return recorder
      .endRecording()
      .toImageSync(_size.width.toInt(), _size.height.toInt());
}

/// The runner of the design's artboards, in 270 x 480 units.
void _runner(Canvas canvas, {Color? only}) {
  void line(List<double> p, int colour, double width) {
    final path = Path()..moveTo(p[0], p[1]);
    for (var i = 2; i < p.length; i += 2) {
      path.lineTo(p[i], p[i + 1]);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = only ?? Color(colour)
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  line([128, 218, 104, 246, 84, 230], 0xFF8F5A3A, 13);
  line([134, 290, 112, 332, 70, 338], 0xFF8F5A3A, 17);
  line([134, 288, 122, 312], 0xFF14161C, 27);
  line([146, 214, 136, 286], 0xFF0077BD, 37);
  line([138, 288, 164, 312], 0xFF1E2129, 28);
  line([166, 314, 176, 332, 166, 388], 0xFFB4764E, 17);
  line([164, 392, 184, 396], 0xFFFFB74D, 13);
  line([150, 220, 160, 258, 192, 242], 0xFFB4764E, 13);
  line([152, 200, 154, 186], 0xFFB4764E, 14);
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(159, 168), width: 36, height: 44),
    Paint()..color = only ?? const Color(0xFFB4764E),
  );
}

class _Runner implements SubjectSegmenter {
  bool there = true;

  @override
  Future<ui.Image?> find(
    Uint8List photo, {
    required Rect crop,
    required double ratio,
  }) async =>
      there ? _draw((c) => _runner(c, only: const Color(0xFFFFFFFF))) : null;
}

class _Photos extends FakePhotoLibrary {
  _Photos(this.bytes);

  final Uint8List bytes;

  @override
  Future<Uint8List?> preview(String photoId, {required int maxSide}) async =>
      bytes;
}

void main() {
  testWidgets('render Depth', (tester) async {
    await tester.runAsync(loadPreviewFonts);
    final out =
        Directory(Platform.environment['PREVIEW_DIR'] ?? 'build/preview')
          ..createSync(recursive: true);
    final width = double.parse(Platform.environment['PREVIEW_WIDTH'] ?? '390');
    late Uint8List photo;
    await tester.runAsync(() async {
      final image = _draw((canvas) {
        void band(double y, double h, int colour) => canvas.drawRect(
              Rect.fromLTWH(0, y, 270, h),
              Paint()..color = Color(colour),
            );
        band(0, 480, 0xFF4C9BDB);
        band(0, 120, 0xFF2F7FC6);
        band(200, 60, 0xFF2F6B45);
        band(256, 18, 0xFF7DB36B);
        band(274, 206, 0xFFC4553A);
        for (final y in [284.0, 306.0, 338.0, 382.0, 440.0]) {
          band(y, 3, 0xFFF6E9E2);
        }
        _runner(canvas);
      });
      photo = (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
    });
    final segmenter = _Runner();
    final db = testDatabase();
    late int id;
    await tester.runAsync(
      () async => id = await ActivityRepository(db).saveManual(
        name: 'Morning Run',
        sportType: 'Run',
        startLocal: DateTime.utc(2026, 11, 12, 7, 31),
        movingTime: 3246,
        distance: 10020,
      ),
    );
    await tester.runAsync(
      () => db.customStatement(
        'UPDATE activities SET polyline = ? WHERE id = ?',
        // A ring, roughly.
        [_ring, id],
      ),
    );
    final key = GlobalKey();
    tester.view
      ..physicalSize = Size(width, 844)
      ..devicePixelRatio = 1;
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ProviderScope(
          overrides: [
            ...baseOverrides(db: db, segmenter: segmenter),
            photoLibraryProvider.overrideWithValue(_Photos(photo)),
          ],
          child: App(
            locale: Locale(Platform.environment['PREVIEW_LANG'] ?? 'en'),
          ),
        ),
      ),
    );
    await settle(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    final drafts = container.read(creationDraftProvider.notifier)
      ..set(
        CreationDraft(
          activityId: id,
          photoId: 'photo:1',
          format: ShareFormat.story,
          crop: const Rect.fromLTWH(0, 0, 1, 1),
          themeId: 'big-distance',
          sticker: const StickerPlacement(
            center: Offset(0.5, 0.36),
            scale: 1.3,
          ),
          extras: [
            ExtraSticker(
              id: 1,
              kind: ExtraKind.route,
              value: RouteStyle.neon.name,
              placement: const StickerPlacement(
                center: Offset(0.53, 0.56),
                scale: 0.9,
              ),
            ),
          ],
        ),
      );
    final router = container.read(routerProvider);
    unawaited(router.push(AppRoutes.editor));
    await settle(tester, rounds: 15);

    Future<void> shot(String name) async {
      await settle(tester);
      await tester.runAsync(() async {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: 1.5);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${out.path}/depth-$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    Future<void> tapIcon(IconData icon) async {
      await tester.tap(find.byIcon(icon).last);
      await settle(tester);
    }

    await shot('toolbar');
    await tapIcon(_depthIcon);
    drafts.setDepthMode(DepthMode.behind);
    await shot('behind');
    drafts
      ..setDepthMode(DepthMode.weave)
      ..setColourPop(on: true);
    await shot('weave');
    await tester.tapAt(tester.getCenter(find.byType(StickerView).first));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Layer'));
    await shot('layer');
    unawaited(router.push(AppRoutes.touchUp));
    await shot('touch-up');
    router.pop();
    await settle(tester);
    segmenter.there = false;
    drafts.setPhoto('photo:2', const Rect.fromLTWH(0, 0, 1, 1));
    await shot('nobody');
  });
}
