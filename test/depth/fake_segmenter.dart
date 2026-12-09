import 'dart:typed_data';
import 'dart:ui';

import 'package:run4share/features/depth/subject_segmenter.dart';

/// [part] of a [width] x [height] mask, filled.
Image maskOf(Rect part, {int width = 100, int height = 100}) {
  final recorder = PictureRecorder();
  Canvas(recorder).drawRect(
    Rect.fromLTRB(
      part.left * width,
      part.top * height,
      part.right * width,
      part.bottom * height,
    ),
    Paint()..color = const Color(0xFFFFFFFF),
  );
  return recorder.endRecording().toImageSync(width, height);
}

/// Finds the same "person" in every photo: a column down the middle.
class FakeSegmenter implements SubjectSegmenter {
  FakeSegmenter({this.person = const Rect.fromLTRB(0.4, 0, 0.6, 1)});

  /// Null: nobody in the photo.
  Rect? person;
  SegmenterException? fail;
  int asked = 0;

  @override
  Future<Image?> find(
    Uint8List photo, {
    required Rect crop,
    required double ratio,
  }) async {
    asked++;
    if (fail case final error?) throw error;
    return switch (person) {
      final person? => maskOf(person),
      null => null,
    };
  }
}
