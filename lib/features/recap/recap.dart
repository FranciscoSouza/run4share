import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/shared/widgets/sport_filter.dart';

/// How far back a recap goes (Francisco, 24 Dec 2026): a month is free,
/// the others are Pro. [lastMonth] is only offered until this month has
/// enough workouts, so nobody finds an empty one on the 1st.
enum RecapPeriod {
  lastMonth(null),
  month(null),
  days30(30),
  days60(60),
  days90(90),
  year(null);

  const RecapPeriod(this.days);

  final int? days;

  bool get free => this == month || this == lastMonth;
}

/// The approved styles, in the order they're offered. Calendar is free.
enum RecapStyle {
  calendar,
  weeks(needsRoutes: true),
  flyThrough(needsRoutes: true),
  bloom(needsRoutes: true),
  report,
  flashback;

  const RecapStyle({this.needsRoutes = false});

  /// Nothing to draw with gym workouts only.
  final bool needsRoutes;
}

const recapLength = Duration(seconds: 10);

/// The image, and the moment My Creations shows: everything is in.
const recapStill = Duration(milliseconds: 9700);

/// NEW tag.
const recapNewId = 'video:recap';

/// The days a recap covers, both included. Wall-clock dates kept as UTC,
/// like `activities.start_local`.
@immutable
class RecapSpan {
  const RecapSpan(this.from, this.to);

  /// [until] is the day it's made. In January the year is the one that
  /// just ended: the new one has nothing to show yet.
  factory RecapSpan.of(RecapPeriod period, DateTime until) {
    final to = DateTime.utc(until.year, until.month, until.day);
    return switch (period) {
      RecapPeriod.month => RecapSpan(DateTime.utc(to.year, to.month), to),
      RecapPeriod.lastMonth => RecapSpan(
          DateTime.utc(to.year, to.month - 1),
          DateTime.utc(to.year, to.month, 0),
        ),
      RecapPeriod.year when to.month == 1 => RecapSpan(
          DateTime.utc(to.year - 1),
          DateTime.utc(to.year - 1, 12, 31),
        ),
      RecapPeriod.year => RecapSpan(DateTime.utc(to.year), to),
      _ => RecapSpan(to.subtract(Duration(days: period.days! - 1)), to),
    };
  }

  final DateTime from;
  final DateTime to;

  int get days => to.difference(from).inDays + 1;

  /// Which day of it [start] is on, from 0; null outside.
  int? dayOf(DateTime start) {
    final n = DateTime.utc(start.year, start.month, start.day)
        .difference(from)
        .inDays;
    return n < 0 || n >= days ? null : n;
  }

  @override
  bool operator ==(Object other) =>
      other is RecapSpan && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}

/// A recap being made: many workouts in one video or image.
@immutable
class Recap {
  const Recap({
    required this.until,
    required this.photoId,
    this.period = RecapPeriod.month,
    this.sport,
    this.style = RecapStyle.calendar,
    this.align = Alignment.center,
    this.zoom = 1,
    this.video = true,
  });

  /// Null when [json] isn't a recap's.
  static Recap? fromJson(Map<String, Object?> json) {
    if (json['recap'] != true) return null;
    try {
      return Recap(
        until: DateTime.parse(json['until']! as String),
        photoId: json['photoId']! as String,
        period: RecapPeriod.values.byName(json['period']! as String),
        sport: SportKind.values.asNameMap()[json['sport']],
        style: RecapStyle.values.byName(json['style']! as String),
        align: Alignment(
          (json['alignX']! as num).toDouble(),
          (json['alignY']! as num).toDouble(),
        ),
        zoom: clampZoom((json['zoom']! as num).toDouble()),
        video: json['video']! as bool,
      );
    } on Object {
      return null;
    }
  }

  /// The day it's made: opened again later, it shows the same days.
  final DateTime until;

  /// `map:` a colour, else the user's photo.
  final String photoId;
  final RecapPeriod period;

  /// From [filterSport]; null: every sport.
  final SportKind? sport;
  final RecapStyle style;

  /// Which part of the photo is seen, and how far zoomed in.
  final Alignment align;
  final double zoom;

  /// Else an image of its last moment.
  final bool video;

  RecapSpan get span => RecapSpan.of(period, until);

  /// Free: a month in Calendar, on a colour.
  bool get needsPro =>
      !period.free ||
      style != RecapStyle.calendar ||
      mapColourById(photoId) == null;

  Recap get free => copyWith(
        period: period.free ? period : RecapPeriod.month,
        style: RecapStyle.calendar,
        photoId: mapColourById(photoId) == null ? mapColours[1].photoId : null,
      );

  /// This recap's workouts out of [all], oldest first.
  List<Activity> workoutsOf(List<Activity> all) {
    final span = this.span;
    return [
      for (final a in all)
        if (span.dayOf(a.startLocal) != null &&
            (sport == null || filterSport(sportKindOf(a.sportType)) == sport))
          a,
    ]..sort((a, b) => a.startLocal.compareTo(b.startLocal));
  }

  Map<String, Object?> toJson() => {
        'recap': true,
        'until': until.toIso8601String(),
        'photoId': photoId,
        'period': period.name,
        if (sport case final sport?) 'sport': sport.name,
        'style': style.name,
        'alignX': align.x,
        'alignY': align.y,
        'zoom': zoom,
        'video': video,
      };

  Recap copyWith({
    String? photoId,
    RecapPeriod? period,
    RecapStyle? style,
    Alignment? align,
    double? zoom,
    bool? video,
  }) =>
      Recap(
        until: until,
        photoId: photoId ?? this.photoId,
        period: period ?? this.period,
        sport: sport,
        style: style ?? this.style,
        align: align ?? this.align,
        zoom: zoom ?? this.zoom,
        video: video ?? this.video,
      );

  Recap withSport(SportKind? sport) => Recap(
        until: until,
        photoId: photoId,
        period: period,
        sport: sport,
        style: style,
        align: align,
        zoom: zoom,
        video: video,
      );
}

final recapProvider = NotifierProvider<RecapNotifier, Recap?>(
  RecapNotifier.new,
);

class RecapNotifier extends Notifier<Recap?> {
  @override
  Recap? build() => null;

  Recap? get recap => state;
  set recap(Recap? recap) => state = recap;
}
