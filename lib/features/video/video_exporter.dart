import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Longest video the app makes.
const maxVideoLength = Duration(seconds: 15);

/// A clip as it is seen: sizes are upright, whatever way it is stored.
@immutable
class VideoInfo {
  const VideoInfo({
    required this.width,
    required this.height,
    required this.duration,
    this.frameRate = 0,
    this.hdr = false,
    this.sound = true,
  });

  final int width;
  final int height;
  final Duration duration;

  /// 0 when the clip doesn't say.
  final double frameRate;
  final bool hdr;
  final bool sound;
}

/// A transparent PNG of the video's size, shown [from] into the video.
@immutable
class VideoOverlay {
  const VideoOverlay(this.path, [this.from = Duration.zero]);

  final String path;
  final Duration from;
}

/// One video to make: [start] to [end] of the clip at [input], the [crop]
/// part of it (fractions from the top left, like photos), [overlays] over
/// it, each until the next one's turn and the last one until the end.
@immutable
class VideoJob {
  const VideoJob({
    required this.input,
    required this.output,
    required this.overlays,
    required this.width,
    required this.height,
    required this.start,
    required this.end,
    required this.crop,
    this.fade = Duration.zero,
    this.behindClouds = false,
    this.sound = true,
  });

  final String input;
  final String output;
  final List<VideoOverlay> overlays;

  /// How long the overlays take to become visible, from the first one's
  /// turn.
  final Duration fade;

  /// Bright, pale parts of the clip pass in front of the overlays.
  final bool behindClouds;
  final int width;
  final int height;
  final Duration start;
  final Duration end;
  final Rect crop;
  final bool sound;
}

enum VideoFailure {
  /// The clip can't be opened or has no picture.
  unreadable,
  cancelled,
  failed,
}

class VideoException implements Exception {
  const VideoException(this.failure, [this.message]);

  final VideoFailure failure;
  final String? message;

  @override
  String toString() => 'VideoException($failure, $message)';
}

/// Makes videos on the phone, behind an interface for tests.
abstract interface class VideoExporter {
  Future<VideoInfo> info(String path);

  /// Upright JPEGs of the clip at [times], at most [height] high. [exact]
  /// gives the very frame; otherwise one close by, much faster.
  Future<List<Uint8List>> thumbnails(
    String path,
    List<Duration> times, {
    required int height,
    bool exact = false,
  });

  /// Writes the MP4; [onProgress] goes from 0 to 1. One at a time.
  Future<void> export(VideoJob job, {ValueChanged<double>? onProgress});

  /// Writes [frames] pictures of [width] x [height], 30 a second and
  /// without sound, as an MP4 at [output]. [frame] gives each one's RGBA
  /// bytes. One at a time.
  Future<void> exportFrames({
    required String output,
    required int width,
    required int height,
    required int frames,
    required Future<Uint8List> Function(int index) frame,
    ValueChanged<double>? onProgress,
  });

  /// Stops the running export, which then throws
  /// [VideoFailure.cancelled].
  Future<void> cancel();
}

/// AVFoundation on iPhone (VideoExporter.swift), Media3 on Android
/// (VideoExporter.kt).
class DeviceVideoExporter implements VideoExporter {
  static const _channel = MethodChannel('run4share/video');

  @override
  Future<VideoInfo> info(String path) => _guard(() async {
        final map = (await _channel.invokeMapMethod<String, Object?>(
          'info',
          {'path': path},
        ))!;
        return VideoInfo(
          width: map['width']! as int,
          height: map['height']! as int,
          duration: Duration(milliseconds: map['durationMs']! as int),
          frameRate: (map['frameRate']! as num).toDouble(),
          hdr: map['hdr']! as bool,
          sound: map['sound']! as bool,
        );
      });

  @override
  Future<List<Uint8List>> thumbnails(
    String path,
    List<Duration> times, {
    required int height,
    bool exact = false,
  }) =>
      _guard(
        () async => (await _channel.invokeListMethod<Uint8List>('thumbnails', {
          'path': path,
          'timesMs': [for (final t in times) t.inMilliseconds],
          'height': height,
          'exact': exact,
        }))!,
      );

  @override
  Future<void> export(VideoJob job, {ValueChanged<double>? onProgress}) =>
      _guard(() async {
        _channel.setMethodCallHandler((call) async {
          if (call.method == 'progress') {
            onProgress?.call((call.arguments as num).toDouble());
          }
        });
        try {
          await _channel.invokeMethod<void>('export', {
            'input': job.input,
            'output': job.output,
            'overlays': [for (final o in job.overlays) o.path],
            'overlayStartsMs': [
              for (final o in job.overlays) _milliseconds(o.from),
            ],
            'fadeMs': job.fade.inMilliseconds,
            'behindClouds': job.behindClouds,
            'width': job.width,
            'height': job.height,
            'startMs': job.start.inMilliseconds,
            'endMs': job.end.inMilliseconds,
            'left': job.crop.left,
            'top': job.crop.top,
            'cropWidth': job.crop.width,
            'cropHeight': job.crop.height,
            'sound': job.sound,
          });
        } finally {
          _channel.setMethodCallHandler(null);
        }
      });

  /// Rounded: a 30th of a second isn't a whole number of them.
  static int _milliseconds(Duration d) => (d.inMicroseconds / 1000).round();

  bool _stopFrames = false;

  @override
  Future<void> exportFrames({
    required String output,
    required int width,
    required int height,
    required int frames,
    required Future<Uint8List> Function(int index) frame,
    ValueChanged<double>? onProgress,
  }) =>
      _guard(() async {
        _stopFrames = false;
        await _channel.invokeMethod<void>('framesStart', {
          'output': output,
          'width': width,
          'height': height,
        });
        try {
          for (var i = 0; i < frames; i++) {
            if (_stopFrames) throw const VideoException(VideoFailure.cancelled);
            // Answered once the frame is taken, so they never pile up.
            await _channel.invokeMethod<void>('frame', await frame(i));
            onProgress?.call((i + 1) / frames);
          }
          if (_stopFrames) throw const VideoException(VideoFailure.cancelled);
          await _channel.invokeMethod<void>('framesEnd');
        } on Object {
          // Closes and deletes the unfinished file.
          await _channel.invokeMethod<void>('framesCancel');
          rethrow;
        }
      });

  @override
  Future<void> cancel() {
    _stopFrames = true;
    return _stop();
  }

  Future<void> _stop() => _channel.invokeMethod<void>('cancel');

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PlatformException catch (e) {
      throw VideoException(
        switch (e.code) {
          'unreadable' || 'noVideo' => VideoFailure.unreadable,
          'cancelled' => VideoFailure.cancelled,
          _ => VideoFailure.failed,
        },
        e.message,
      );
    }
  }
}

final videoExporterProvider = Provider<VideoExporter>(
  (ref) => DeviceVideoExporter(),
);

/// The middle of a [width] x [height] clip that fills [ratio] (width over
/// height), as fractions of the clip.
Rect centredCrop({
  required int width,
  required int height,
  required double ratio,
}) {
  final source = width / height;
  final w = math.min<double>(1, ratio / source);
  final h = math.min<double>(1, source / ratio);
  return Rect.fromLTWH((1 - w) / 2, (1 - h) / 2, w, h);
}
