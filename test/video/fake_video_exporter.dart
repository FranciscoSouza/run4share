import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:run4share/features/video/video_exporter.dart';

import '../photos/fake_photo_library.dart' show testPhoto;

class FakeVideoExporter implements VideoExporter {
  final jobs = <VideoJob>[];

  /// What every clip is; null: it can't be opened.
  VideoInfo? clip = const VideoInfo(
    width: 1920,
    height: 1080,
    duration: Duration(seconds: 40),
  );

  @override
  Future<VideoInfo> info(String path) async =>
      clip ?? (throw const VideoException(VideoFailure.unreadable));

  @override
  Future<List<Uint8List>> thumbnails(
    String path,
    List<Duration> times, {
    required int height,
    bool exact = false,
  }) async {
    stillsAt = times.last;
    return [for (final _ in times) testPhoto];
  }

  /// The last picture asked for.
  Duration? stillsAt;

  @override
  Future<void> export(VideoJob job, {ValueChanged<double>? onProgress}) async {
    if (fail case final error?) throw error;
    jobs.add(job);
    File(job.output).writeAsBytesSync([1, 2, 3]);
  }

  /// Frames asked for by exportFrames; only the first and last are drawn.
  int frames = 0;
  final drawn = <Uint8List>[];

  /// Thrown by both exports when set.
  VideoException? fail;

  @override
  Future<void> exportFrames({
    required String output,
    required int width,
    required int height,
    required int frames,
    required Future<Uint8List> Function(int index) frame,
    ValueChanged<double>? onProgress,
  }) async {
    if (fail case final error?) throw error;
    this.frames = frames;
    for (final i in [0, frames - 1]) {
      drawn.add(await frame(i));
      onProgress?.call((i + 1) / frames);
    }
    File(output).writeAsBytesSync([1, 2, 3]);
  }

  @override
  Future<void> cancel() async {}
}
