import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Width of the picture a cut-out is made from: an exported image's.
const maskWidth = 1080;

enum SegmenterFailure {
  /// Android: Google Play services hasn't the model yet, and can't get it.
  unavailable,
  failed,
}

class SegmenterException implements Exception {
  const SegmenterException(this.failure, [this.message]);

  final SegmenterFailure failure;
  final String? message;

  @override
  String toString() => 'SegmenterException(${failure.name}, $message)';
}

/// Finds who or what stands out in a photo, on the phone; behind an
/// interface so tests can fake it.
abstract interface class SubjectSegmenter {
  /// The subject in the [crop] (fractions) of [photo], [ratio] wide to
  /// high: opaque where it is, see-through elsewhere. Null when there's
  /// nobody and nothing. Throws [SegmenterException].
  Future<ui.Image?> find(
    Uint8List photo, {
    required ui.Rect crop,
    required double ratio,
  });
}

/// Apple Vision (SubjectFinder.swift) and ML Kit (SubjectFinder.kt).
class DeviceSubjectSegmenter implements SubjectSegmenter {
  static const _channel = MethodChannel('run4share/subject');

  /// The first time on Android waits for a download.
  static const _patience = Duration(seconds: 45);

  @override
  Future<ui.Image?> find(
    Uint8List photo, {
    required ui.Rect crop,
    required double ratio,
  }) async {
    final height = (maskWidth / ratio).round();
    try {
      final alpha = await _channel.invokeMethod<Uint8List>('find', {
        'rgba': await _cropped(photo, crop, height),
        'width': maskWidth,
        'height': height,
      }).timeout(_patience);
      return alpha == null ? null : await _image(alpha, height);
    } on PlatformException catch (e) {
      throw SegmenterException(
        SegmenterFailure.values.asNameMap()[e.code] ?? SegmenterFailure.failed,
        e.message,
      );
    } on TimeoutException {
      throw const SegmenterException(SegmenterFailure.unavailable, 'timeout');
    } on MissingPluginException catch (e) {
      throw SegmenterException(SegmenterFailure.failed, e.message);
    }
  }

  static Future<Uint8List> _cropped(
    Uint8List photo,
    ui.Rect crop,
    int height,
  ) async {
    final codec = await ui.instantiateImageCodec(photo);
    final whole = (await codec.getNextFrame()).image;
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      whole,
      ui.Rect.fromLTWH(
        crop.left * whole.width,
        crop.top * whole.height,
        crop.width * whole.width,
        crop.height * whole.height,
      ),
      ui.Rect.fromLTWH(0, 0, maskWidth.toDouble(), height.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    final part = await picture.toImage(maskWidth, height);
    final data = await part.toByteData();
    codec.dispose();
    whole.dispose();
    picture.dispose();
    part.dispose();
    return data!.buffer.asUint8List();
  }

  static Future<ui.Image> _image(Uint8List alpha, int height) {
    // White, multiplied by its opacity as the engine expects.
    final rgba = Uint32List(alpha.length);
    for (var i = 0; i < alpha.length; i++) {
      rgba[i] = alpha[i] * 0x01010101;
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba.buffer.asUint8List(),
      maskWidth,
      height,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }
}

final subjectSegmenterProvider =
    Provider<SubjectSegmenter>((ref) => DeviceSubjectSegmenter());
