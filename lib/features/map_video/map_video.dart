import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:run4share/app/material.dart';
import 'package:run4share/features/photos/photo_library.dart';

/// The route in a corner with the splits above, or filling the screen.
enum MapLayout { side, big }

/// What can be shown, in the order it's drawn.
enum MapStat { distance, pace, time, heartRate, climb, splits }

/// How long a map video can be, in seconds.
const mapVideoLengths = [6, 10, 15];

/// Photo ID of a plain colour behind a map video.
const mapColourPrefix = 'map:';

/// A colour background and the route and text that go with it.
@immutable
class MapColour {
  const MapColour(
    this.name, {
    required this.swatch,
    required this.top,
    required this.bottom,
    required this.ink,
    required this.accent,
  });

  final String name;

  /// How it looks in the row of colours.
  final Color swatch;
  final Color top;
  final Color bottom;

  /// The route and the text.
  final Color ink;

  /// The moving part of the route, and the bars.
  final Color accent;

  String get photoId => '$mapColourPrefix$name';
}

const mapColours = [
  MapColour(
    'daylight',
    swatch: Color(0xFFB9DFF2),
    top: Color(0xFFF4FAFD),
    bottom: Color(0xFFB9DFF2),
    ink: Color(0xFF0D2233),
    accent: Color(0xFF0077BD),
  ),
  MapColour(
    'forest',
    swatch: Color(0xFF0E4A43),
    top: Color(0xFF0E4A43),
    bottom: Color(0xFF062A27),
    ink: Color(0xFFFFFFFF),
    accent: Color(0xFFB9F56A),
  ),
  MapColour(
    'coral',
    swatch: Color(0xFFF0655C),
    top: Color(0xFFDE5048),
    bottom: Color(0xFF9E2B36),
    ink: Color(0xFFFFFFFF),
    accent: Color(0xFFFFDD75),
  ),
  MapColour(
    'sun',
    swatch: Color(0xFFFFC93C),
    top: Color(0xFFFFE08A),
    bottom: Color(0xFFFFC02E),
    ink: Color(0xFF2B1D05),
    accent: Color(0xFFC62D12),
  ),
  MapColour(
    'violet',
    swatch: Color(0xFF3B1E8F),
    top: Color(0xFF3B1E8F),
    bottom: Color(0xFF190B45),
    ink: Color(0xFFFFFFFF),
    accent: Color(0xFFFF8AC9),
  ),
];

/// The colour with [photoId]; null for photos and pictures.
MapColour? mapColourById(String photoId) {
  for (final c in mapColours) {
    if (c.photoId == photoId) return c;
  }
  return null;
}

/// A map video being made: the activity, what's behind the route and what
/// shows (Francisco, 10 Dec 2026). Its figures move, unlike the ones on
/// the user's own videos.
@immutable
class MapVideo {
  const MapVideo({
    required this.activityId,
    required this.photoId,
    this.align = Alignment.center,
    this.zoom = 1,
    this.layout = MapLayout.side,
    this.chosen,
    this.seconds = 10,
  });

  /// Null when [json] isn't a map video's.
  static MapVideo? fromJson(Map<String, Object?> json) {
    if (json['mapVideo'] != true) return null;
    try {
      final stats = json['stats'] as List?;
      final seconds = json['seconds'];
      return MapVideo(
        activityId: json['activityId']! as int,
        photoId: json['photoId']! as String,
        align: Alignment(
          (json['alignX']! as num).toDouble(),
          (json['alignY']! as num).toDouble(),
        ),
        zoom: clampZoom((json['zoom'] as num?)?.toDouble() ?? 1),
        layout: MapLayout.values.byName(json['layout']! as String),
        chosen: stats == null
            ? null
            : {
                for (final s in stats)
                  if (MapStat.values.asNameMap()[s] case final stat?) stat,
              },
        seconds: mapVideoLengths.contains(seconds) ? seconds! as int : 10,
      );
    } on Object {
      return null;
    }
  }

  final int activityId;

  /// `map:` a colour, else a photo or a template's picture.
  final String photoId;

  /// Which part of a photo that isn't 9:16 is seen.
  final Alignment align;

  /// How far the user pinched into their photo: 1 fills the frame, up to
  /// [maxZoom] (feedback, 19 Dec 2026: crop out a Zwift screenshot's bar).
  final double zoom;
  final MapLayout layout;

  /// What the user chose to show; null until they do: the layout's own.
  final Set<MapStat>? chosen;
  final int seconds;

  Duration get length => Duration(seconds: seconds);

  Set<MapStat> get stats =>
      chosen ??
      switch (layout) {
        MapLayout.side => const {
            MapStat.distance,
            MapStat.pace,
            MapStat.time,
            MapStat.splits,
          },
        MapLayout.big => const {
            MapStat.distance,
            MapStat.pace,
            MapStat.time,
            MapStat.heartRate,
          },
      };

  /// Free: the side map on a colour (Francisco, 10 Dec 2026).
  bool get needsPro =>
      layout == MapLayout.big || mapColourById(photoId) == null;

  Map<String, Object?> toJson() => {
        'mapVideo': true,
        'activityId': activityId,
        'photoId': photoId,
        'alignX': align.x,
        'alignY': align.y,
        if (zoom != 1) 'zoom': zoom,
        'layout': layout.name,
        if (chosen case final chosen?)
          'stats': [for (final s in chosen) s.name],
        'seconds': seconds,
      };

  MapVideo copyWith({
    String? photoId,
    Alignment? align,
    double? zoom,
    MapLayout? layout,
    Set<MapStat>? chosen,
    int? seconds,
  }) =>
      MapVideo(
        activityId: activityId,
        photoId: photoId ?? this.photoId,
        align: align ?? this.align,
        zoom: zoom ?? this.zoom,
        layout: layout ?? this.layout,
        chosen: chosen ?? this.chosen,
        seconds: seconds ?? this.seconds,
      );
}

final mapVideoProvider =
    NotifierProvider<MapVideoNotifier, MapVideo?>(MapVideoNotifier.new);

class MapVideoNotifier extends Notifier<MapVideo?> {
  @override
  MapVideo? build() => null;

  MapVideo? get video => state;
  set video(MapVideo? video) => state = video;

  void setLayout(MapLayout layout) => state = state?.copyWith(layout: layout);

  void setSeconds(int seconds) => state = state?.copyWith(seconds: seconds);

  void toggle(MapStat stat) {
    final now = state;
    if (now == null) return;
    final stats = {...now.stats};
    if (!stats.remove(stat)) stats.add(stat);
    state = now.copyWith(chosen: stats);
  }

  /// The free style: the side map on a colour.
  void makeFree() {
    final now = state;
    if (now == null) return;
    state = now.copyWith(
      layout: MapLayout.side,
      photoId: mapColourById(now.photoId) == null
          ? mapColours.first.photoId
          : now.photoId,
    );
  }
}

/// The most a photo behind the route can be zoomed.
const maxZoom = 4.0;

double clampZoom(double zoom) => zoom.clamp(1.0, maxZoom);

/// The part of an image of [image]'s size that fills [ratio] (width over
/// height), as fractions of it; [zoom] above 1 shows a smaller part.
Rect alignedCrop(
  Size image,
  Alignment align, {
  double ratio = 9 / 16,
  double zoom = 1,
}) {
  final source = image.width / image.height;
  final w = math.min<double>(1, ratio / source) / zoom;
  final h = math.min<double>(1, source / ratio) / zoom;
  return Rect.fromLTWH(
    (1 - w) * (align.x + 1) / 2,
    (1 - h) * (align.y + 1) / 2,
    w,
    h,
  );
}

/// [align] after a finger moved the photo [by] in a box of [box]'s size,
/// zoomed in [zoom] times.
Alignment dragged(
  Alignment align,
  Offset by,
  Size box,
  Size image, {
  double zoom = 1,
}) {
  final crop = alignedCrop(image, align, zoom: zoom);
  double move(double from, double by, double side, double shown) {
    final hidden = side / shown - side;
    return hidden < 1 ? from : (from - by * 2 / hidden).clamp(-1.0, 1.0);
  }

  return Alignment(
    move(align.x, by.dx, box.width, crop.width),
    move(align.y, by.dy, box.height, crop.height),
  );
}

/// A photo or picture behind the route, decoded; null when it's gone.
final FutureProviderFamily<ui.Image?, String> mapPhotoProvider =
    FutureProvider.autoDispose.family<ui.Image?, String>((ref, photoId) async {
  if (mapColourById(photoId) != null) return null;
  final bytes =
      await ref.watch(photoLibraryProvider).preview(photoId, maxSide: 2560);
  if (bytes == null) return null;
  final codec = await ui.instantiateImageCodec(bytes);
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  ref.onDispose(image.dispose);
  return image;
});
