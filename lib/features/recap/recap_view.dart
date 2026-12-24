import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderFamily;
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/activities/strava_sync.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_video_view.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/recap/recap.dart';
import 'package:run4share/features/recap/recap_data.dart';
import 'package:run4share/features/recap/recap_scene.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/video/loop_clock.dart';

/// The recap's workouts and figures; the same until its days, its sport or
/// the workouts change. Hundreds of routes aren't worked out for each tap.
final ProviderFamily<RecapData, (RecapPeriod, DateTime, SportKind?)>
    recapDataProvider =
    Provider.autoDispose.family<RecapData, (RecapPeriod, DateTime, SportKind?)>(
  (ref, of) => RecapData.of(
    Recap(period: of.$1, until: of.$2, photoId: '').withSport(of.$3),
    ref.watch(activitiesProvider).value ?? const [],
    ref.watch(routePrivacyProvider),
  ),
);

/// The month a new recap opens on, and Home and Create show.
typedef RecapMonth = ({
  RecapPeriod period,
  RecapData data,

  /// Worth showing: at least three workouts.
  bool enough,

  /// Every workout of it is on the phone: else a total would be too low.
  bool complete,
});

/// This month; the one before until there are [recapFewest] workouts in it
/// (Francisco, 24 Dec 2026). Asks Strava for nothing.
final ProviderFamily<RecapMonth, DateTime> recapMonthProvider =
    Provider.autoDispose.family<RecapMonth, DateTime>((ref, today) {
  RecapData of(RecapPeriod period) =>
      ref.watch(recapDataProvider((period, today, null)));
  var period = RecapPeriod.month;
  var data = of(period);
  if (data.workouts.length < recapFewest) {
    final before = of(RecapPeriod.lastMonth);
    if (before.workouts.length >= recapFewest) {
      (period, data) = (RecapPeriod.lastMonth, before);
    }
  }
  final strava = [
    for (final a in ref.watch(activitiesProvider).value ?? const <Activity>[])
      if (a.source == ActivitySource.strava) a.startLocal,
  ];
  return (
    period: period,
    data: data,
    enough: data.workouts.length >= recapFewest,
    // Strava's come newest first, so an older one means none is missing.
    complete: strava.isEmpty ||
        strava.any((start) => start.isBefore(data.span.from)) ||
        ref.watch(stravaSyncProvider.select((s) => s.reachedEnd)),
  );
});

const recapFewest = 3;

extension RecapDataRef on WidgetRef {
  RecapData recapData(Recap recap) =>
      watch(recapDataProvider((recap.period, recap.until, recap.sport)));

  RecapMonth recapMonth() => watch(recapMonthProvider(_today()));
  RecapMonth readRecapMonth() => read(recapMonthProvider(_today()));

  /// The same all day, so it's worked out once.
  DateTime _today() {
    final now = read(clockProvider)();
    return DateTime(now.year, now.month, now.day);
  }
}

/// A recap playing, 9:16. Nothing without workouts.
class RecapView extends ConsumerStatefulWidget {
  const RecapView({
    required this.recap,
    this.playing = true,
    this.watermark = true,
    super.key,
  });

  final Recap recap;
  final bool playing;

  /// Off in the app's own pages.
  final bool watermark;

  @override
  ConsumerState<RecapView> createState() => _RecapViewState();
}

class _RecapViewState extends ConsumerState<RecapView> {
  Object? _of;
  late RecapScene _scene;

  @override
  Widget build(BuildContext context) {
    final data = ref.recapData(widget.recap);
    final units = ref.watch(unitsProvider);
    final key = (data, units, Localizations.localeOf(context));
    if (key != _of) {
      _of = key;
      _scene = RecapScene(data, mapFormat(context, units));
    }
    final recap = widget.recap.shownWith(data);
    return AspectRatio(
      aspectRatio: 9 / 16,
      child: LoopClock(
        playing: widget.playing && recap.video,
        // Another style starts from its beginning.
        replay: (recap.style, recap.period, recap.sport),
        length: recapLength,
        still: recapStill,
        builder: (context, moment) => RepaintBoundary(
          child: CustomPaint(
            painter: _RecapPainter(
              scene: _scene,
              recap: recap,
              photo: mapColourById(recap.photoId) == null
                  ? ref.watch(mapPhotoProvider(recap.photoId)).value
                  : null,
              moment: moment,
              watermark: widget.watermark && !ref.watch(isProProvider),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _RecapPainter extends CustomPainter {
  _RecapPainter({
    required this.scene,
    required this.recap,
    required this.photo,
    required this.moment,
    required this.watermark,
  }) : super(repaint: moment);

  final RecapScene scene;
  final Recap recap;
  final ui.Image? photo;
  final ValueListenable<Duration> moment;
  final bool watermark;

  @override
  void paint(Canvas canvas, Size size) => scene.paint(
        canvas,
        size,
        moment.value.inMicroseconds / 1e6,
        recap,
        photo: photo,
        watermark: watermark,
      );

  @override
  bool shouldRepaint(_RecapPainter old) =>
      old.scene != scene ||
      old.recap != recap ||
      old.photo != photo ||
      old.moment != moment ||
      old.watermark != watermark;
}
