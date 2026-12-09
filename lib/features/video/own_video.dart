import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/pro/free_items.dart';
import 'package:run4share/features/stickers/extra_sticker_view.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/features/video/video_motion.dart';

/// Opens the system picker for one clip; the path of the picker's copy.
/// No permission on either platform, like photos.
typedef PickVideo = Future<String?> Function();

final pickVideoProvider = Provider<PickVideo>(
  (ref) => () async =>
      (await ImagePicker().pickVideo(source: ImageSource.gallery))?.path,
);

/// Shortest part of a clip to keep; a shorter clip is used whole.
const minVideoLength = Duration(seconds: 1);

/// What people can put on their own video, one by one (Francisco, 8 Dec
/// 2026). Photos keep their themes.
enum VideoStat {
  distance(metric: Metric.distance),
  time(metric: Metric.time),
  rate(metric: Metric.rate),
  heartRate(metric: Metric.heartRate),
  climb(metric: Metric.elevation),
  calories(metric: Metric.calories),
  effort(metric: Metric.effort),
  maxHeartRate(metric: Metric.maxHeartRate),
  bestRate(metric: Metric.bestRate),
  route(kind: ExtraKind.route, value: 'neon'),
  splits(kind: ExtraKind.splits, value: splitBars),
  heartChart(kind: ExtraKind.heartRate),
  paceChart(kind: ExtraKind.pace),
  elevationChart(kind: ExtraKind.elevation),
  shoe(kind: ExtraKind.shoe);

  const VideoStat({this.metric, this.kind, this.value = ''});

  /// A figure with its name...
  final Metric? metric;

  /// ...or one of the data stickers photos have.
  final ExtraKind? kind;
  final String value;

  /// The same rule as on photos.
  bool get isFree => switch (kind) {
        final kind? => extraIsFree(kind, value),
        null => true,
      };

  /// Whether the activity has it.
  bool availableIn(StickerData data, StickerFacts facts) => switch (this) {
        VideoStat.route => facts.activity.polyline != null,
        VideoStat.splits => facts.activity.splitsJson != null,
        VideoStat.heartChart => facts.charts.heartRate != null,
        VideoStat.paceChart => facts.charts.pace != null,
        VideoStat.elevationChart => facts.charts.elevation != null,
        // A ride's gear is a bike.
        VideoStat.shoe =>
          facts.gear != null && data.sportKind != SportKind.ride,
        _ => data.has(metric!),
      };
}

/// On the video from the start, when the activity has them.
const List<VideoStat> _firstStats = [
  VideoStat.distance,
  VideoStat.time,
  VideoStat.rate,
  VideoStat.heartRate,
  VideoStat.route,
];

@immutable
class VideoSticker {
  const VideoSticker({
    required this.stat,
    required this.placement,
    this.colour,
  });

  final VideoStat stat;
  final StickerPlacement placement;

  /// Null: the sticker's own.
  final StickerColour? colour;

  VideoSticker copyWith({
    StickerPlacement? placement,
    StickerColour? colour,
  }) =>
      VideoSticker(
        stat: stat,
        placement: placement ?? this.placement,
        colour: colour ?? this.colour,
      );
}

/// The first of [places] with no sticker on it yet, else the first.
Offset _firstFree(List<Offset> places, Iterable<VideoSticker> others) =>
    places.firstWhere(
      (at) => !others.any((o) => (o.placement.center - at).distance < 0.02),
      orElse: () => places.first,
    );

/// Where [stat] goes first: figures in the first free row, down the left,
/// then the right, then the middle; the route at the top right; the charts
/// from the bottom up. [others] are the
/// stickers already there.
StickerPlacement firstPlacement(
  VideoStat stat,
  ShareFormat format,
  Iterable<VideoSticker> others,
) {
  final height = 1080 / format.ratio;
  switch (stat) {
    case VideoStat.route:
      return StickerPlacement(center: Offset(0.82, 190 / height), scale: 0.36);
    case VideoStat.splits:
      return StickerPlacement(center: Offset(0.72, 640 / height), scale: 0.5);
    case VideoStat.shoe:
      return StickerPlacement(center: Offset(0.7, 420 / height), scale: 0.6);
    case VideoStat.heartChart ||
          VideoStat.paceChart ||
          VideoStat.elevationChart:
      return StickerPlacement(
        center: _firstFree(
          [
            for (var i = 0; i < 3; i++)
              Offset(0.5, 1 - (280 + i * 340) / height),
          ],
          others,
        ),
        scale: 0.9,
      );
    case _:
      // The last row stays clear of the watermark.
      final rows = ((height - 350) / 180).floor() + 1;
      return StickerPlacement(
        center: _firstFree(
          [
            for (final (x, from) in const [(0.2, 0), (0.8, 2), (0.5, 0)])
              for (var i = from; i < rows; i++)
                Offset(x, (150 + i * 180) / height),
          ],
          others,
        ),
      );
  }
}

/// The user's clip with their stats: which part, how it's cropped, what's
/// on it.
@immutable
class OwnVideo {
  const OwnVideo({
    required this.activityId,
    required this.path,
    required this.info,
    required this.start,
    required this.end,
    required this.crop,
    this.format = ShareFormat.story,
    this.sound = true,
    this.stickers,
    this.motion = VideoMotion.still,
    this.appear = const Duration(seconds: 1),
    this.clouds = false,
  });

  final int activityId;

  /// The picker's copy of the clip, in the phone's temporary storage.
  final String path;
  final VideoInfo info;
  final Duration start;
  final Duration end;

  /// As fractions of the upright clip.
  final Rect crop;
  final ShareFormat format;
  final bool sound;

  /// Null until the stats step has put the first ones there.
  final List<VideoSticker>? stickers;

  final VideoMotion motion;

  /// When the stats come, from the start of the kept part.
  final Duration appear;

  /// Bright parts of the clip pass in front of the stats.
  final bool clouds;

  MotionTiming get timing => MotionTiming(motion, appear, length);

  /// A sticker lies on a surface: Pro, like motion.
  bool get onSurface =>
      stickers?.any((s) => s.placement.surface != StickerSurface.flat) ?? false;

  /// Motion is Pro.
  bool get moves => motion != VideoMotion.still || clouds;

  Duration get length => end - start;
  bool get hasSound => sound && info.sound;

  OwnVideo copyWith({
    Duration? start,
    Duration? end,
    Rect? crop,
    ShareFormat? format,
    bool? sound,
    List<VideoSticker>? stickers,
    VideoMotion? motion,
    Duration? appear,
    bool? clouds,
  }) =>
      OwnVideo(
        activityId: activityId,
        path: path,
        info: info,
        start: start ?? this.start,
        end: end ?? this.end,
        crop: crop ?? this.crop,
        format: format ?? this.format,
        sound: sound ?? this.sound,
        stickers: stickers ?? this.stickers,
        motion: motion ?? this.motion,
        appear: appear ?? this.appear,
        clouds: clouds ?? this.clouds,
      );
}

final ownVideoProvider =
    NotifierProvider<OwnVideoNotifier, OwnVideo?>(OwnVideoNotifier.new);

class OwnVideoNotifier extends Notifier<OwnVideo?> {
  @override
  OwnVideo? build() => null;

  /// Starts with the clip at [path]. Another clip for the same activity
  /// keeps the format, the sound, the stickers and their motion. Throws a
  /// [VideoException] when the clip can't be opened.
  Future<void> open(int activityId, String path) async {
    final info = await ref.read(videoExporterProvider).info(path);
    if (info.width <= 0 || info.height <= 0 || info.duration <= Duration.zero) {
      throw const VideoException(VideoFailure.unreadable);
    }
    final old = state;
    final same = old?.activityId == activityId ? old : null;
    final format = same?.format ?? ShareFormat.story;
    state = OwnVideo(
      activityId: activityId,
      path: path,
      info: info,
      start: Duration.zero,
      end: info.duration < maxVideoLength ? info.duration : maxVideoLength,
      crop: _wholeCrop(info, format),
      format: format,
      sound: same?.sound ?? true,
      stickers: same?.stickers,
      motion: same?.motion ?? VideoMotion.still,
      appear: same?.appear ?? const Duration(seconds: 1),
      clouds: same?.clouds ?? false,
    );
    // Clips are big; the last one isn't needed any more.
    if (old != null && old.path != path) {
      try {
        File(old.path).deleteSync();
      } on FileSystemException {
        // Gone already.
      }
    }
  }

  static Rect _wholeCrop(VideoInfo info, ShareFormat format) => centredCrop(
        width: info.width,
        height: info.height,
        ratio: format.ratio,
      );

  void _change(OwnVideo Function(OwnVideo) change) {
    if (state case final video?) state = change(video);
  }

  void trim(Duration start, Duration end) =>
      _change((v) => v.copyWith(start: start, end: end));

  /// [zoom] 1 shows as much of the clip as the format can; [centre] is
  /// kept inside the clip.
  void crop(Offset centre, double zoom) => _change((v) {
        final whole = _wholeCrop(v.info, v.format);
        final w = whole.width / zoom;
        final h = whole.height / zoom;
        return v.copyWith(
          crop: Rect.fromLTWH(
            (centre.dx - w / 2).clamp(0, math.max(0, 1 - w)),
            (centre.dy - h / 2).clamp(0, math.max(0, 1 - h)),
            w,
            h,
          ),
        );
      });

  /// How far in the crop is, 1 being all the way out.
  double get zoom {
    final v = state;
    if (v == null) return 1;
    return _wholeCrop(v.info, v.format).width / v.crop.width;
  }

  /// The canvas changes shape, so every sticker goes back to its first
  /// place in the new one; which ones, colours and surfaces stay.
  void setFormat(ShareFormat format) => _change((v) {
        final stickers = v.stickers;
        List<VideoSticker>? placed;
        if (stickers != null) {
          placed = [];
          for (final s in stickers) {
            placed.add(
              s.copyWith(
                placement: firstPlacement(s.stat, format, placed)
                    .copyWith(surface: s.placement.surface),
              ),
            );
          }
        }
        return v.copyWith(
          format: format,
          crop: _wholeCrop(v.info, format),
          stickers: placed,
        );
      });

  void setMotion(VideoMotion motion) =>
      _change((v) => v.copyWith(motion: motion));

  void setAppear(Duration at) => _change((v) => v.copyWith(appear: at));

  void setClouds({required bool on}) => _change((v) => v.copyWith(clouds: on));

  void setSound({required bool on}) => _change((v) => v.copyWith(sound: on));

  /// The first stickers, once, from what the activity has.
  void addFirst(Set<VideoStat> available) => _change((v) {
        if (v.stickers != null) return v;
        final placed = <VideoSticker>[];
        for (final stat in _firstStats.where(available.contains)) {
          placed.add(
            VideoSticker(
              stat: stat,
              placement: firstPlacement(stat, v.format, placed),
            ),
          );
        }
        return v.copyWith(stickers: placed);
      });

  void toggle(VideoStat stat) => _change((v) {
        final stickers = v.stickers ?? const [];
        if (stickers.any((s) => s.stat == stat)) {
          return v.copyWith(
            stickers: [
              for (final s in stickers)
                if (s.stat != stat) s,
            ],
          );
        }
        return v.copyWith(
          stickers: [
            ...stickers,
            VideoSticker(
              stat: stat,
              placement: firstPlacement(stat, v.format, stickers),
            ),
          ],
        );
      });

  void _changeSticker(
    VideoStat stat,
    VideoSticker Function(VideoSticker) change,
  ) =>
      _change(
        (v) => v.copyWith(
          stickers: [
            for (final s in v.stickers ?? const <VideoSticker>[])
              if (s.stat == stat) change(s) else s,
          ],
        ),
      );

  void place(VideoStat stat, StickerPlacement placement) =>
      _changeSticker(stat, (s) => s.copyWith(placement: placement));

  void setSurface(VideoStat stat, StickerSurface surface) => _changeSticker(
        stat,
        (s) => s.copyWith(placement: s.placement.copyWith(surface: surface)),
      );

  /// Every sticker plain again.
  void flatten() => _change(
        (v) => v.copyWith(
          stickers: [
            for (final s in v.stickers ?? const <VideoSticker>[])
              s.copyWith(
                placement: s.placement.copyWith(surface: StickerSurface.flat),
              ),
          ],
        ),
      );

  void setColour(VideoStat stat, StickerColour colour) =>
      _changeSticker(stat, (s) => s.copyWith(colour: colour));
}
