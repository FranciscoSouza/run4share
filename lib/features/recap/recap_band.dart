import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_video_view.dart';
import 'package:run4share/features/recap/recap.dart';
import 'package:run4share/features/recap/recap_card.dart';
import 'package:run4share/features/recap/recap_data.dart';
import 'package:run4share/features/recap/recap_view.dart';
import 'package:run4share/features/remote/remote_flags.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/video/loop_clock.dart';
import 'package:run4share/features/video/scene_canvas.dart';
import 'package:run4share/features/video/scene_kit.dart';
import 'package:run4share/l10n/l10n.dart';

/// "196 km", or "9:08:00" when nothing has a distance.
String recapTotal(RecapData data, ActivityFormat format) => data.byDistance
    ? '${format.grouped(data.metres / format.metresPerUnit)} '
        '${format.distanceUnit}'
    : format.duration(data.seconds);

/// The month so far on Home, above the activities (Francisco chose it out
/// of three, 24 Dec 2026): each day fills in with its route; a tap opens
/// the recap. Drawn from the workouts on the phone, so it asks Strava for
/// nothing. Until the third workout it's the month before; not there when
/// that has too few as well, or while recaps are off.
class RecapBand extends ConsumerWidget {
  const RecapBand({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(recapEnabledProvider)) return const SizedBox.shrink();
    final colour = mapColours[1];
    final (period: _, :data, :enough, :complete) = ref.recapMonth();
    if (!enough) return const SizedBox.shrink();
    final l10n = context.l10n;
    final format = mapFormat(context, ref.watch(unitsProvider));
    final title = l10n.recapYourPeriod(format.date('LLLL', data.span.from));
    final total = complete ? recapTotal(data, format) : '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Semantics(
            button: true,
            label: '${[title, if (complete) total].join(', ')}. '
                '${l10n.recapTitle}',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () {
                ref.track(
                  AnalyticsEvent.createChoice,
                  {'kind': 'recap', 'from': 'home'},
                );
                openRecap(context, ref, photoId: colour.photoId);
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: AspectRatio(
                  aspectRatio: _BandPainter.area.aspectRatio,
                  child: LoopClock(
                    length: recapLength,
                    still: recapStill,
                    builder: (context, moment) => RepaintBoundary(
                      child: CustomPaint(
                        painter: _BandPainter(
                          data: data,
                          title: title.toUpperCase(),
                          total: total.toUpperCase(),
                          colour: colour,
                          moment: moment,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BandPainter extends CustomPainter {
  _BandPainter({
    required this.data,
    required this.title,
    required this.total,
    required this.colour,
    required this.moment,
  }) : super(repaint: moment);

  static const area = Size(358, 128);

  final RecapData data;
  final String title;
  final String total;
  final MapColour colour;
  final ValueListenable<Duration> moment;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / area.width);
    final c = SceneCanvas(canvas);
    canvas.drawRect(
      Offset.zero & area,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, area.height),
          [colour.top, colour.bottom],
        ),
    );
    c
      ..text(
        16,
        32,
        25,
        title,
        weight: FontWeight.w800,
        italic: true,
        align: TextAlign.start,
        color: colour.ink,
        maxWidth: 215,
      )
      ..text(
        342,
        32,
        25,
        total,
        weight: FontWeight.w800,
        italic: true,
        align: TextAlign.end,
        color: colour.accent,
        maxWidth: 100,
      );
    // Two rows, or one early in the month.
    final days = data.span.days;
    final columns = math.max(12, (days / 2).ceil());
    final rows = (days / columns).ceil();
    final cell = 330 / columns;
    final byDay = <int, RecapWorkout>{};
    for (final w in data.workouts) {
      final other = byDay[w.day];
      // Two on one day: one with a route, else the longer.
      if (other == null ||
          (w.route != null && other.route == null) ||
          ((w.route == null) == (other.route == null) &&
              data.measure(w) > data.measure(other))) {
        byDay[w.day] = w;
      }
    }
    final now = span(moment.value.inMicroseconds / 1e6, 0.2, 6.2) * (days + 2);
    for (var d = 0; d < days; d++) {
      final at = Offset(
        14 + (d % columns + 0.5) * cell,
        (rows == 1 ? 80 : 62) + d ~/ columns * 36,
      );
      final w = byDay[d];
      final part = ((now - d) / 1.4).clamp(0.0, 1.0);
      if (w == null || part <= 0) {
        c.circle(at.dx, at.dy, 1.4, colour.ink.withValues(alpha: 0.45));
        continue;
      }
      final hot = part < 1 || w == data.longest;
      final ink = hot ? colour.accent : colour.ink;
      final route = w.route;
      if (route == null) {
        c.circle(at.dx, at.dy, 4 * easeOut(part), ink);
        continue;
      }
      final scale = cell * 0.84;
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(scale);
      c.stroke(
        part >= 1 ? route.centred.whole : route.centred.upTo(part).$1,
        ink,
        1.5 / scale,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BandPainter old) =>
      old.data != data ||
      old.title != title ||
      old.total != total ||
      old.moment != moment;
}
