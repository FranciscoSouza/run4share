import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/activities/strava_sync.dart';
import 'package:run4share/features/map_video/map_scene.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/video/loop_clock.dart';
import 'package:run4share/l10n/l10n.dart';

ActivityFormat mapFormat(BuildContext context, Units units) => ActivityFormat(
      l10n: context.l10n,
      locale: Localizations.localeOf(context).toString(),
      units: units,
    );

/// Strava gives the splits and the recordings only with the activity's
/// details. Without them the figures rise evenly.
Future<void> fetchMapDetails(WidgetRef ref, Activity activity) async {
  try {
    await ref
        .read(stravaSyncProvider.notifier)
        .fetchDetails(activity)
        .timeout(const Duration(seconds: 10));
  } on Object catch (error) {
    debugPrint('Map video details failed: $error');
  }
}

/// The moment My Creations shows, and the preview when nothing moves: the
/// whole route.
Duration mapStill(MapVideo video) =>
    video.length - const Duration(milliseconds: 500);

/// A map video playing, 9:16.
class MapVideoView extends ConsumerStatefulWidget {
  const MapVideoView({
    required this.activity,
    required this.video,
    this.playing = true,
    this.sample = false,
    super.key,
  });

  final Activity activity;
  final MapVideo video;
  final bool playing;

  /// A made-up activity in the app's own pages: the whole route, without
  /// the watermark.
  final bool sample;

  @override
  ConsumerState<MapVideoView> createState() => _MapVideoViewState();
}

class _MapVideoViewState extends ConsumerState<MapVideoView> {
  /// Working the route out isn't done for each finger move.
  Object? _of;
  MapScene? _scene;

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final units = ref.watch(unitsProvider);
    final privacy =
        widget.sample ? const RoutePrivacy() : ref.watch(routePrivacyProvider);
    final key = (
      widget.activity,
      units,
      privacy,
      Localizations.localeOf(context),
    );
    if (key != _of) {
      _of = key;
      _scene = MapScene.of(widget.activity, mapFormat(context, units), privacy);
    }
    final photo = mapColourById(video.photoId) == null
        ? ref.watch(mapPhotoProvider(video.photoId)).value
        : null;
    final scene = _scene;
    if (scene == null) return const RouteTooShort();
    return AspectRatio(
      aspectRatio: 9 / 16,
      child: LoopClock(
        playing: widget.playing,
        length: video.length,
        still: mapStill(video),
        builder: (context, moment) => RepaintBoundary(
          child: CustomPaint(
            painter: _MapPainter(
              scene: scene,
              video: video,
              photo: photo,
              moment: moment,
              watermark: !widget.sample && !ref.watch(isProProvider),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

/// Instead of the preview when nothing of the route is left to show.
class RouteTooShort extends StatelessWidget {
  const RouteTooShort({super.key});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 9 / 16,
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                context.l10n.routeTooShort,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.scene,
    required this.video,
    required this.photo,
    required this.moment,
    required this.watermark,
  }) : super(repaint: moment);

  final MapScene scene;
  final MapVideo video;
  final ui.Image? photo;
  final ValueListenable<Duration> moment;
  final bool watermark;

  @override
  void paint(Canvas canvas, Size size) => scene.paint(
        canvas,
        size,
        moment.value.inMicroseconds / 1e6,
        video,
        photo: photo,
        watermark: watermark,
      );

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.scene != scene ||
      old.video != video ||
      old.photo != photo ||
      old.moment != moment ||
      old.watermark != watermark;
}
