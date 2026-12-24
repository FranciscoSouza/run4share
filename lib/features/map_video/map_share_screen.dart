import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/map_video/map_scene.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_video_view.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/photos/template_pictures.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/share/strava_steps_sheet.dart';
import 'package:run4share/features/video/finished_video.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/features/video/video_render.dart';
import 'package:run4share/features/video/video_share_body.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/stage_page.dart';

/// Share, for a map video: the first button tapped makes the MP4.
class MapShareScreen extends ConsumerStatefulWidget {
  const MapShareScreen({super.key});

  @override
  ConsumerState<MapShareScreen> createState() => _MapShareScreenState();
}

class _MapShareScreenState extends ConsumerState<MapShareScreen> {
  VideoAction? _busy;
  double? _progress;
  FinishedVideo? _video;
  String? _message;
  Future<void>? _details;

  late final VideoExporter _exporter = ref.read(videoExporterProvider);

  @override
  void dispose() {
    if (_progress != null) unawaited(_exporter.cancel());
    super.dispose();
  }

  Future<FinishedVideo?> _make(MapVideo map) async {
    if (_video case final video?) return video;
    setState(() => _progress = 0);
    try {
      await _details;
      final activity =
          await ref.read(activityRepositoryProvider).byId(map.activityId);
      if (activity == null || !mounted) return null;
      final colour = mapColourById(map.photoId) != null;
      // Watched by the preview, so it isn't let go of while it's used.
      final photo =
          colour ? null : await ref.read(mapPhotoProvider(map.photoId).future);
      if (!colour && photo == null) {
        throw const VideoException(VideoFailure.unreadable, 'photo');
      }
      if (!mounted) return null;
      final scene = MapScene.of(
        activity,
        mapFormat(context, ref.read(unitsProvider)),
        ref.read(routePrivacyProvider),
      );
      if (scene == null) return null;
      final watermark = !ref.read(isProProvider);
      final path = await renderVideo(
        exporter: _exporter,
        folder: await ref.read(videoFolderProvider)(),
        name: 'map',
        length: map.length,
        paint: (canvas, size, at) => scene.paint(
          canvas,
          size,
          at.inMicroseconds / 1e6,
          map,
          photo: photo,
          watermark: watermark,
        ),
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (!mounted) return null;
      ref.read(newItemsProvider.notifier).used(mapVideoNewId);
      return _video = FinishedVideo(
        path: path,
        width: videoWidth,
        height: videoHeight,
        stillAt: mapStill(map),
        activityId: activity.id,
        activityName: activity.name,
        format: ShareFormat.story,
        settings: map.toJson(),
        tracked: {
          'mode': 'map_video',
          'which': map.layout.name,
          'from': mapBackgroundKind(map.photoId),
          'extras_count': map.stats.length,
        },
      );
    } finally {
      _progress = null;
      if (mounted) setState(() {});
    }
  }

  Future<void> _run(
    VideoAction action,
    MapVideo map,
    Activity activity,
  ) async {
    if (_busy != null) return;
    final l10n = context.l10n;
    void say(String text) {
      if (mounted) setState(() => _message = text);
    }

    setState(() {
      _busy = action;
      _message = null;
    });
    try {
      final video = await _make(map);
      if (video == null || !mounted) return;
      final saved = await video.run(
        ref,
        l10n,
        action,
        say: say,
        thenStrava: () async {
          if (!mounted) return;
          await continueToStrava(
            context,
            ref,
            activityName: activity.name,
            stravaId: activity.sourceId!,
            say: say,
            video: true,
          );
        },
      );
      if (saved != null && mounted) {
        unawaited(context.push(AppRoutes.saved(saved)));
      }
    } on Object catch (error) {
      // Leaving the screen cancels it: nothing to say then.
      if (!mounted) return;
      debugPrint('Map video failed: $error');
      ref.track(AnalyticsEvent.exportFailed, {'reason': 'map_video'});
      say(l10n.videoFailed);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final map = ref.watch(mapVideoProvider);
    final activity = map == null
        ? null
        : ref.watch(activityByIdProvider(map.activityId)).value;
    // The watermark is in the file: make it again without.
    ref.listen(isProProvider, (_, __) => _video = null);
    if (activity != null) _details ??= fetchMapDetails(ref, activity);
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) => BarOrRail(
          title: l10n.actionShare,
          body: map == null || activity == null
              ? const StageLoading()
              : VideoShareBody(
                  label: activity.name,
                  // Still while the file is made: all the phone's power
                  // goes there.
                  preview: MapVideoView(
                    activity: activity,
                    video: map,
                    playing: _progress == null,
                  ),
                  ready: l10n.videoReady(videoHeight, map.seconds),
                  progress: _progress,
                  message: _message,
                  busy: _busy,
                  made: _video != null,
                  strava: activity.source == ActivitySource.strava &&
                      activity.sourceId != null,
                  onAction: (action) => _run(action, map, activity),
                ),
        ),
      ),
    );
  }
}

/// For analytics: what's behind the route, never which photo.
String mapBackgroundKind(String photoId) => mapColourById(photoId) != null
    ? 'map_colour'
    : templatePictureName(photoId) != null
        ? 'map_picture'
        : 'map_photo';
