import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/video/loop_clock.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/l10n.dart';

/// [template] playing in a loop, 9:16. With [playing] false it shows one
/// still moment. Without [stats] it shows the sport's sample.
class VideoTemplateView extends ConsumerWidget {
  const VideoTemplateView({
    required this.template,
    this.stats,
    this.playing = true,
    this.watermark = true,
    super.key,
  });

  final VideoTemplate template;
  final SceneStats? stats;
  final bool playing;
  final bool watermark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = this.stats ?? sampleStats(context, ref, template);
    return AspectRatio(
      aspectRatio: 9 / 16,
      child: LoopClock(
        playing: playing,
        builder: (context, moment) => RepaintBoundary(
          child: CustomPaint(
            painter: SceneViewPainter(
              template: template,
              stats: stats,
              watermark: watermark,
              moment: moment,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Run · Video · Pro": sport, that it moves, and Pro while locked.
String videoWhat(
  AppLocalizations l10n,
  VideoTemplate template, {
  required bool isPro,
}) =>
    [
      sportName(l10n, template.sport),
      l10n.videoLabel,
      if (template.pro && !isPro) 'Pro',
    ].join(' · ');

/// The sample figures for [template]'s sport, in the user's language and
/// units.
SceneStats sampleStats(
  BuildContext context,
  WidgetRef ref,
  VideoTemplate template,
) {
  final l10n = context.l10n;
  return SceneStats.of(
    sampleActivityFor(template.sport, name: sportName(l10n, template.sport)),
    ActivityFormat(
      l10n: l10n,
      locale: Localizations.localeOf(context).toString(),
      units: ref.watch(unitsProvider),
    ),
  );
}

class SceneViewPainter extends CustomPainter {
  SceneViewPainter({
    required this.template,
    required this.stats,
    required this.watermark,
    required this.moment,
    this.figures = true,
  }) : super(repaint: moment);

  final VideoTemplate template;
  final SceneStats stats;
  final bool watermark;
  final ValueListenable<Duration> moment;

  /// The scene's own figures.
  final bool figures;

  @override
  void paint(Canvas canvas, Size size) => paintVideoTemplate(
        canvas,
        size,
        template,
        moment.value.inMicroseconds / 1e6,
        stats,
        watermark: watermark,
        figures: figures,
      );

  @override
  bool shouldRepaint(SceneViewPainter old) =>
      old.template != template ||
      old.stats != stats ||
      old.watermark != watermark ||
      old.moment != moment ||
      old.figures != figures;
}
