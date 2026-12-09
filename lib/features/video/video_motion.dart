import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';

/// How the stats come onto the user's clip.
enum VideoMotion {
  /// The first figure runs up from 0, then the others appear.
  countUp(Duration(seconds: 2)),
  fadeIn(Duration(milliseconds: 900)),

  /// There from the first frame.
  still(Duration.zero);

  const VideoMotion(this.length);

  final Duration length;
}

/// The stickers at one moment: how far the figure has counted, how visible
/// the others are, and how visible all of them are. Each 0 to 1.
typedef MotionLook = ({double count, double others, double all});

const MotionLook finishedLook = (count: 1, others: 1, all: 1);
const MotionLook hiddenLook = (count: 0, others: 0, all: 0);

/// [motion] on a clip of a certain length, starting [from] into it.
@immutable
class MotionTiming {
  /// [from] is moved earlier when the motion wouldn't end in time.
  factory MotionTiming(VideoMotion motion, Duration from, Duration clip) {
    final latest = latestStart(motion, clip);
    return MotionTiming._(
      motion,
      motion == VideoMotion.still
          ? Duration.zero
          : (from > latest ? latest : from),
      _lengthIn(motion, clip),
    );
  }

  const MotionTiming._(this.motion, this.from, this.length);

  /// Short clips get a shorter motion.
  static Duration _lengthIn(VideoMotion motion, Duration clip) {
    final most = clip * 0.6;
    return motion.length < most ? motion.length : most;
  }

  /// The last whole second that still leaves the finished stats on screen
  /// for half a second.
  static Duration latestStart(VideoMotion motion, Duration clip) {
    const rest = Duration(milliseconds: 500);
    final latest = clip - _lengthIn(motion, clip) - rest;
    return Duration(seconds: math.max(0, latest.inSeconds));
  }

  final VideoMotion motion;
  final Duration from;
  final Duration length;

  /// Everything is there from now on.
  Duration get end => from + length;

  MotionLook at(Duration time) {
    if (motion == VideoMotion.still || time >= end) return finishedLook;
    if (time < from) return hiddenLook;
    final p = (time - from).inMicroseconds / length.inMicroseconds;
    if (motion == VideoMotion.fadeIn) return (count: 1, others: 1, all: p);
    // Fast, then slower towards the final figure.
    final run = math.min<double>(1, p / 0.9);
    return (
      count: 1 - math.pow(1 - run, 3).toDouble(),
      others: ((p - 0.7) / 0.3).clamp(0, 1),
      all: 1,
    );
  }
}

/// The figures that can run up from 0; the first one on the video does.
/// Pace can't: 0:00 would be the fastest.
const List<Metric> countingMetrics = [
  Metric.distance,
  Metric.time,
  Metric.elevation,
  Metric.heartRate,
  Metric.calories,
];

/// [whole] with [metric] at [share] of its final value.
StickerData countedStickerData(
  StickerData whole,
  Activity activity,
  ActivityFormat format,
  Metric? metric,
  double share,
) {
  final stat = whole.stats[metric];
  if (stat == null || share >= 1) return whole;
  final value = switch (metric) {
    Metric.distance => format.distance((activity.distance ?? 0) * share),
    Metric.time => format.duration((activity.movingTime * share).floor()),
    Metric.elevation => format.elevation((activity.elevationGain ?? 0) * share),
    Metric.heartRate => '${((activity.averageHeartrate ?? 0) * share).round()}',
    Metric.calories => NumberFormat('0', format.l10n.localeName)
        .format((activity.calories ?? 0) * share),
    _ => stat.value,
  };
  return whole.withStats({
    metric!: StickerStat(label: stat.label, value: value, unit: stat.unit),
  });
}

/// "Behind bright areas": bright, pale parts of the clip are drawn again over
/// the stickers. How much of a pixel comes in front: 0 up to [_dull], all
/// of it from [_pale], of red, green and blue weighed so that blue sky and
/// warm colours stay behind. The same numbers are in VideoExporter.swift
/// and VideoExporter.kt.
const _red = 0.5;
const _green = 0.2;
const _blue = 0.3;
const _dull = 0.74;
const _pale = 0.92;

/// Leaves only the clouds of a picture, the rest see-through.
const cloudsFilter = ColorFilter.matrix([
  1, 0, 0, 0, 0, //
  0, 1, 0, 0, 0, //
  0, 0, 1, 0, 0, //
  _red / (_pale - _dull),
  _green / (_pale - _dull),
  _blue / (_pale - _dull),
  0,
  -255 * _dull / (_pale - _dull),
]);
