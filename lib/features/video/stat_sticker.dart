import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_text.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/editor/surface.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/stickers/chart_data.dart';
import 'package:run4share/features/stickers/extra_sticker_view.dart';
import 'package:run4share/features/video/own_video.dart';
import 'package:run4share/features/video/video_motion.dart';
import 'package:run4share/l10n/l10n.dart';

const _shadow = [
  Shadow(color: Color(0x73000000), blurRadius: 14, offset: Offset(0, 3)),
];

/// One figure beside an orange bar, its name above it, in canvas units.
class StatSticker extends StatelessWidget {
  const StatSticker({
    required this.label,
    required this.value,
    this.colour = StickerColour.white,
    super.key,
  });

  final String label;
  final String value;
  final StickerColour colour;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: AppText.stickerValue.fontFamily,
      color: colour.color,
      height: 1,
      shadows: colour.isLight ? _shadow : null,
    );
    // Part of an image: the phone's font size never changes it.
    return MediaQuery.withNoTextScaling(
      child: ConstrainedBox(
        // Figures of one width line up down the left side.
        constraints: const BoxConstraints(minWidth: 320),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 146,
              color: const Color(0xFFFF7A1A),
            ),
            const SizedBox(width: 30),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: style.copyWith(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: style.copyWith(
                    fontSize: 108,
                    fontWeight: FontWeight.w700,
                    // Running figures don't make the text jump.
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "KILOMETRES", "PACE /KM", "METRES CLIMBED": the unit is in the name.
String videoStatCaption(
  AppLocalizations l10n,
  Metric metric,
  StickerStat stat,
  Units units,
) {
  final unit = units == Units.km ? 'km' : 'mi';
  return switch (metric) {
    Metric.distance => l10n.sceneDistance(unit),
    Metric.elevation => l10n.sceneClimbed(unit),
    Metric.rate ||
    Metric.bestRate =>
      '${stat.label} ${stat.unit}'.toUpperCase(),
    _ => stat.label.toUpperCase(),
  };
}

/// The whole workout's figures for a video: those photos have, and the
/// highest heart rate and fastest pace (speed on a ride) in the recording.
StickerData videoStickerData(StickerFacts facts, ActivityFormat format) {
  final l10n = format.l10n;
  final data = stickerDataFor(facts.activity, format);
  final ride = data.sportKind == SportKind.ride;
  return data.withStats({
    if (facts.charts.heartRate case final chart?)
      Metric.maxHeartRate: StickerStat(
        label: l10n.statMaxHeartRate,
        value: '${chart.max.round()}',
        unit: 'BPM',
      ),
    if (facts.charts.pace case final chart?)
      Metric.bestRate: switch (metresPerUnit(facts.units) / chart.best) {
        final speed when ride => StickerStat(
            label: l10n.statTopSpeed,
            value: format.speed(speed),
            unit: format.speedUnit,
          ),
        final speed => StickerStat(
            label: l10n.statBestPace,
            value: format.pace(speed),
            unit: format.paceUnit,
          ),
      },
  });
}

/// The name on its button.
String videoStatName(AppLocalizations l10n, VideoStat stat, StickerData data) =>
    switch (stat) {
      VideoStat.distance => l10n.statDistance,
      VideoStat.time => l10n.statTime,
      VideoStat.rate => data.stats[Metric.rate]?.label ?? l10n.statPace,
      VideoStat.heartRate =>
        data.stats[Metric.heartRate]?.label ?? l10n.statHeartRate,
      VideoStat.climb => l10n.statElevation,
      VideoStat.calories => l10n.statCalories,
      VideoStat.effort => l10n.statEffort,
      VideoStat.maxHeartRate => l10n.statMaxHeartRate,
      VideoStat.bestRate =>
        data.stats[Metric.bestRate]?.label ?? l10n.statBestPace,
      VideoStat.route => l10n.stickerRoute,
      VideoStat.splits => l10n.chartSplits,
      VideoStat.heartChart => l10n.ownVideoHeartChart,
      VideoStat.paceChart => l10n.ownVideoPaceChart,
      VideoStat.elevationChart => l10n.ownVideoElevationChart,
      VideoStat.shoe => l10n.formShoe,
    };

/// The figure among [stickers] that runs up from 0, if any.
Metric? countingMetric(List<VideoSticker> stickers, StickerData data) =>
    countingMetrics
        .where((m) => data.has(m) && stickers.any((s) => s.stat.metric == m))
        .firstOrNull;

/// [stickers] as canvas items; those the activity can't draw are left out.
/// [look] is where the motion is: the first counting figure is there before
/// the others.
List<CanvasItem> videoItems(
  AppLocalizations l10n,
  List<VideoSticker> stickers,
  StickerData data,
  StickerFacts facts, [
  MotionLook look = finishedLook,
]) {
  final shown = [
    for (final s in stickers)
      if (s.stat.availableIn(data, facts)) s,
  ];
  final counting = countingMetric(stickers, data);
  return [
    for (final s in shown)
      CanvasItem(
        id: s.stat,
        placement: s.placement,
        child: Opacity(
          opacity: look.all *
              (counting == null
                  // Nothing to wait for.
                  ? look.count
                  : s.stat.metric == counting
                      ? 1
                      : look.others),
          child: switch (s.stat.metric) {
            final metric? => StatSticker(
                label: videoStatCaption(
                  l10n,
                  metric,
                  data.stats[metric]!,
                  facts.units,
                ),
                value: data.stats[metric]!.value,
                colour: surfaceColour(s.placement.surface, s.colour) ??
                    StickerColour.white,
              ),
            null => ExtraStickerView(
                kind: s.stat.kind!,
                value: s.stat.value,
                facts: facts,
                colour: surfaceColour(s.placement.surface, s.colour),
              ),
          },
        ),
      ),
  ];
}
