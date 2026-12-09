import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/share/share_screen.dart' show exportWidth;
import 'package:run4share/features/video/own_video.dart';
import 'package:run4share/features/video/video_motion.dart';

/// A video's height in [format]; every video is [exportWidth] wide.
int exportHeight(ShareFormat format) =>
    exportWidth * format.height ~/ format.width;

/// One picture of the stickers: when it's shown, from the start of the
/// video, and where the motion is.
typedef OverlayMoment = ({Duration from, MotionLook look});

/// The pictures [video] needs: one for each frame while a figure counts up,
/// else one. Fading is left to the exporter.
List<OverlayMoment> overlayMoments(OwnVideo video) {
  final timing = video.timing;
  if (timing.motion == VideoMotion.countUp) {
    const frame = Duration(microseconds: 33333);
    final frames = (timing.length.inMicroseconds / frame.inMicroseconds).ceil();
    return [
      for (var i = 0; i <= frames; i++)
        (
          from: timing.from + frame * i,
          look: i == frames ? finishedLook : timing.at(timing.from + frame * i),
        ),
    ];
  }
  return [(from: timing.from, look: finishedLook)];
}

/// Writes the stickers inside [boundary] (a [RepaintBoundary] around a
/// clear canvas) as the transparent PNG the exporter lays over a clip.
Future<void> writeOverlay(
  GlobalKey boundary,
  ShareFormat format,
  File file,
) async {
  final height = exportHeight(format);
  final box =
      boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await box.toImage(pixelRatio: exportWidth / box.size.width);
  // Encoders need exact, even sizes: rounding can be a pixel out.
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawImageRect(
    image,
    Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
    Offset.zero & Size(exportWidth.toDouble(), height.toDouble()),
    Paint()..filterQuality = FilterQuality.medium,
  );
  final picture = recorder.endRecording();
  final exact = await picture.toImage(exportWidth, height);
  final data = await exact.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  exact.dispose();
  await file.writeAsBytes(data!.buffer.asUint8List(), flush: true);
}
