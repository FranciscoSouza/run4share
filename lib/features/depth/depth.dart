import 'dart:ui';

import 'package:flutter/foundation.dart';

/// Where a sticker stands to the person in the photo (phase 32).
enum StickerLayer {
  front,

  /// Part in front, the rest behind: the left half, or a route's lower
  /// half.
  through,
  behind,
}

/// The three ways to place every sticker at once.
enum DepthMode {
  /// On top of the photo, as always.
  flat,

  /// All behind the person.
  behind,

  /// Behind, with the route looping round the person.
  weave,
}

/// One touch-up of the cut-out: a brush stroke that adds to it or takes
/// away. Measured in the cropped photo: points as fractions of its width
/// and height, the brush as a fraction of its width.
@immutable
class MaskStroke {
  const MaskStroke({
    required this.add,
    required this.width,
    required this.points,
  });

  factory MaskStroke.fromJson(Map<String, Object?> json) {
    final numbers = (json['points']! as List).cast<num>();
    return MaskStroke(
      add: json['add']! as bool,
      width: (json['width']! as num).toDouble(),
      points: [
        for (var i = 0; i + 1 < numbers.length; i += 2)
          Offset(numbers[i].toDouble(), numbers[i + 1].toDouble()),
      ],
    );
  }

  final bool add;
  final double width;
  final List<Offset> points;

  Map<String, Object?> toJson() => {
        'add': add,
        'width': _short(width),
        'points': [
          for (final p in points) ...[_short(p.dx), _short(p.dy)],
        ],
      };

  /// A tenth of a pixel on a 1080 image is close enough.
  static double _short(double v) => (v * 10000).round() / 10000;
}

/// A draft's depth. Each sticker keeps its own layer; [mode] is the last
/// choice for all of them, and what a new sticker follows.
@immutable
class DepthSettings {
  const DepthSettings({
    this.mode = DepthMode.flat,
    this.colourPop = false,
    this.strokes = const [],
  });

  /// Drafts saved before depth existed are flat.
  factory DepthSettings.fromJson(Map<String, Object?>? json) => json == null
      ? const DepthSettings()
      : DepthSettings(
          mode: DepthMode.values.asNameMap()[json['mode']] ?? DepthMode.flat,
          colourPop: json['colourPop'] as bool? ?? false,
          strokes: [
            for (final stroke in (json['strokes'] as List?) ?? const [])
              MaskStroke.fromJson(stroke as Map<String, Object?>),
          ],
        );

  final DepthMode mode;

  /// The person in colour, the rest of the photo in black and white or in
  /// its effect.
  final bool colourPop;

  /// Touch-ups of this photo's cut-out.
  final List<MaskStroke> strokes;

  DepthSettings copyWith({
    DepthMode? mode,
    bool? colourPop,
    List<MaskStroke>? strokes,
  }) =>
      DepthSettings(
        mode: mode ?? this.mode,
        colourPop: colourPop ?? this.colourPop,
        strokes: strokes ?? this.strokes,
      );

  Map<String, Object?> toJson() => {
        'mode': mode.name,
        'colourPop': colourPop,
        'strokes': [for (final stroke in strokes) stroke.toJson()],
      };
}
