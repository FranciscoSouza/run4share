import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_text.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_video_view.dart';
import 'package:run4share/features/onboarding/depth_scene.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/video/video_template_view.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/l10n.dart';

/// The space the art is laid out in; it's scaled to the phone.
const artSize = Size(254, 290);

/// Page 5: six Pro videos, standing still.
const _proVideos = [
  'kettle-swing',
  'northern-lights',
  'race-morning',
  'waterfall',
  'tulip-fields',
  'neon-gym',
];

/// One introduction page's picture (1 to 5), drawn live with the app's own
/// videos, so numbers, units and language follow the user. Pro ones are
/// drawn regardless of Pro: a preview.
class OnboardingArt extends ConsumerWidget {
  const OnboardingArt({required this.page, this.playing = true, super.key});

  final int page;
  final bool playing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Semantics(
      label: switch (page) {
        1 => l10n.onboardingArtLabel1,
        2 => l10n.onboardingArtLabel2,
        3 => l10n.onboardingArtLabel3,
        4 => l10n.onboardingArtLabel4,
        _ => l10n.onboardingArtLabel5,
      },
      image: true,
      excludeSemantics: true,
      // Part of the picture: the phone's font size doesn't change it.
      child: MediaQuery.withNoTextScaling(
        child: FittedBox(
          child: SizedBox.fromSize(
            size: artSize,
            child: page == 2
                ? const _Workouts()
                : Stack(clipBehavior: Clip.none, children: _videos(context)),
          ),
        ),
      ),
    );
  }

  List<Widget> _videos(BuildContext context) {
    Widget video(String id) => _scene(videoTemplateById(id)!, playing: playing);
    return switch (page) {
      1 => [
          _Frame(
            left: 2,
            top: 40,
            width: 118,
            turn: -7,
            child: video('big-air'),
          ),
          _Frame(
            left: 134,
            top: 40,
            width: 118,
            turn: 7,
            child: video('sunflower-sun'),
          ),
          _Frame(
            left: 55,
            top: 14,
            width: 144,
            ring: true,
            child: video('rio-sunrise'),
          ),
        ],
      3 => [
          _Frame(left: 0, top: 44, width: 112, child: video('king')),
          _Frame(left: 142, top: 44, width: 112, child: video('on-top')),
          _Frame(
            left: 50,
            top: 8,
            width: 154,
            ring: true,
            child: MapVideoView(
              activity: sampleActivityFor(
                SportKind.run,
                name: context.l10n.onboardingMorningRun,
              ),
              video: MapVideo(
                activityId: 0,
                photoId: mapColours[1].photoId,
                layout: MapLayout.big,
              ),
              sample: true,
              playing: playing,
            ),
          ),
        ],
      4 => [
          _Frame(
            left: 46,
            top: 0,
            width: 163,
            child: _scene(depthScene, playing: playing),
          ),
        ],
      _ => [
          for (final (i, id) in _proVideos.indexed)
            _Frame(
              left: i % 3 * 93,
              top: i < 3 ? 12 : 143,
              width: 68,
              child: _scene(videoTemplateById(id)!, playing: false),
            ),
        ],
    };
  }

  static Widget _scene(VideoTemplate template, {required bool playing}) =>
      VideoTemplateView(
        template: template,
        watermark: false,
        playing: playing,
      );
}

/// [OnboardingArt] for an open Duo, whose left half it fills: the bike
/// whole height on page 4, columns of videos on page 5.
class FillingArt extends StatelessWidget {
  const FillingArt({required this.page, required this.playing, super.key});

  final int page;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (page == 4) {
      return Semantics(
        label: l10n.onboardingArtLabel4,
        image: true,
        excludeSemantics: true,
        child: FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: 360,
            height: 640,
            child: OnboardingArt._scene(depthScene, playing: playing),
          ),
        ),
      );
    }
    if (page == 5) {
      return Semantics(
        label: l10n.onboardingArtLabel5,
        image: true,
        excludeSemantics: true,
        child: ClipRect(
          child: LayoutBuilder(
            builder: (context, box) {
              const gap = 12.0;
              final width = (box.maxWidth - gap * 4) / 3;
              final step = width * 16 / 9 + gap;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var column = 0; column < 3; column++)
                    for (var row = 0; row < 4; row++)
                      Positioned(
                        left: gap + column * (width + gap),
                        // The middle column is out of step with the others.
                        top: (row - (column == 1 ? 0.75 : 0.25)) * step,
                        width: width,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: OnboardingArt._scene(
                            videoTemplateById(
                              _proVideos[
                                  (column * 2 + row) % _proVideos.length],
                            )!,
                            playing: false,
                          ),
                        ),
                      ),
                ],
              );
            },
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: OnboardingArt(page: page, playing: playing),
    );
  }
}

/// A 9:16 picture at its place in the art.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.left,
    required this.top,
    required this.width,
    required this.child,
    this.turn = 0,
    this.ring = false,
  });

  final double left;
  final double top;
  final double width;

  /// In degrees.
  final double turn;

  /// A gap in the page's colour, where it lies over the others.
  final bool ring;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned(
        left: left,
        top: top,
        width: width,
        child: Transform.rotate(
          angle: turn * math.pi / 180,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                if (ring)
                  const BoxShadow(color: AppColors.neutral0, spreadRadius: 4),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: child,
            ),
          ),
        ),
      );
}

/// Page 2: three workouts waiting, each with a ready picture.
class _Workouts extends ConsumerWidget {
  const _Workouts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final format = ActivityFormat(
      l10n: l10n,
      locale: Localizations.localeOf(context).toString(),
      units: ref.watch(unitsProvider),
    );
    Widget card(
      String video,
      SportKind sport,
      String name,
      List<Metric> metrics,
    ) {
      final stats =
          stickerDataFor(sampleActivityFor(sport, name: name), format).stats;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.neutral10,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.neutral20),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: OnboardingArt._scene(
                  videoTemplateById(video)!,
                  playing: false,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.secondary.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.neutral100,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final metric in metrics)
                        Text(
                          [
                            stats[metric]!.value,
                            if (stats[metric]!.unit case final unit?) unit,
                          ].join(' '),
                          style: AppText.onboardingTitle.copyWith(
                            fontSize: 22,
                            color: AppColors.neutral100,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 8,
      children: [
        card('race-morning', SportKind.run, l10n.onboardingMorningRun, const [
          Metric.distance,
          Metric.time,
        ]),
        card('tulip-fields', SportKind.ride, l10n.onboardingEveningRide, const [
          Metric.distance,
          Metric.time,
        ]),
        card('neon-gym', SportKind.workout, l10n.onboardingStrength, const [
          Metric.time,
          Metric.calories,
        ]),
      ],
    );
  }
}
