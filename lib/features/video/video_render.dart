import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/video/video_exporter.dart';

const videoWidth = 1080;
const videoHeight = 1920;
const videoFrameRate = 30;

/// Where finished videos wait to be saved or shared: the cache, emptied
/// before each new one.
final videoFolderProvider = Provider<Future<Directory> Function()>(
  (ref) => () async => Directory(
        '${(await getTemporaryDirectory()).path}/videos',
      ),
);

/// Draws a video of [length] frame by frame into an MP4; its
/// path. [prepare] is waited for before each frame. Frames with the same
/// [look], when given, are the same picture and drawn once.
Future<String> renderVideo({
  required VideoExporter exporter,
  required Directory folder,
  required String name,
  required void Function(Canvas canvas, Size size, Duration at) paint,
  Future<void> Function(Duration at)? prepare,
  Object Function(Duration at)? look,
  int height = videoHeight,
  Duration length = draftVideoLength,
  ValueChanged<double>? onProgress,
}) async {
  if (folder.existsSync()) folder.deleteSync(recursive: true);
  folder.createSync(recursive: true);
  final output = '${folder.path}/run4share-$name.mp4';
  Object? lastLook;
  Uint8List? last;
  await exporter.exportFrames(
    output: output,
    width: videoWidth,
    height: height,
    frames: length.inSeconds * videoFrameRate,
    onProgress: onProgress,
    frame: (index) async {
      final at = Duration(microseconds: index * 1000000 ~/ videoFrameRate);
      final now = look?.call(at);
      if (last case final same? when now != null && now == lastLook) {
        return same;
      }
      await prepare?.call(at);
      final recorder = ui.PictureRecorder();
      paint(
        Canvas(recorder),
        Size(videoWidth.toDouble(), height.toDouble()),
        at,
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(videoWidth, height);
      final bytes = await image.toByteData();
      picture.dispose();
      image.dispose();
      lastLook = now;
      return last = bytes!.buffer.asUint8List();
    },
  );
  return output;
}
