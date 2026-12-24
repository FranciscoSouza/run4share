import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_video_view.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/rate/rate_prompt.dart';
import 'package:run4share/features/recap/recap.dart';
import 'package:run4share/features/recap/recap_data.dart';
import 'package:run4share/features/recap/recap_scene.dart';
import 'package:run4share/features/recap/recap_view.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/share/share_actions.dart';
import 'package:run4share/features/share/share_screen.dart' show storyHashtag;
import 'package:run4share/features/video/finished_video.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/features/video/video_render.dart';
import 'package:run4share/features/video/video_share_body.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/stage_page.dart';

/// Share, for a recap: the first button tapped makes the MP4 or the PNG.
class RecapShareScreen extends ConsumerStatefulWidget {
  const RecapShareScreen({super.key});

  @override
  ConsumerState<RecapShareScreen> createState() => _RecapShareScreenState();
}

class _RecapShareScreenState extends ConsumerState<RecapShareScreen> {
  VideoAction? _busy;
  double? _progress;
  FinishedVideo? _video;

  /// The image, once it's in My Creations.
  ({Uint8List png, int creation})? _image;
  String? _message;

  late final VideoExporter _exporter = ref.read(videoExporterProvider);

  @override
  void dispose() {
    if (_progress != null) unawaited(_exporter.cancel());
    super.dispose();
  }

  Map<String, Object> _tracked(Recap recap) => {
        'mode': recap.video ? 'recap' : 'recap_image',
        'which': recap.style.name,
        'value': recap.period.name,
        'from':
            mapColourById(recap.photoId) == null ? 'map_photo' : 'map_colour',
      };

  /// Draws [recap] at one moment, in seconds.
  Future<void Function(Canvas, Size, double)> _painter(
    Recap recap,
    RecapScene scene,
  ) async {
    final colour = mapColourById(recap.photoId) != null;
    // Watched by the preview, so it isn't let go of while it's used.
    final photo =
        colour ? null : await ref.read(mapPhotoProvider(recap.photoId).future);
    if (!colour && photo == null) {
      throw const VideoException(VideoFailure.unreadable, 'photo');
    }
    final watermark = !ref.read(isProProvider);
    void paint(Canvas canvas, Size size, double t) => scene.paint(
          canvas,
          size,
          t,
          recap,
          photo: photo,
          watermark: watermark,
        );
    return paint;
  }

  Future<FinishedVideo?> _makeVideo(
    Recap recap,
    RecapScene scene,
    String name,
  ) async {
    if (_video case final video?) return video;
    setState(() => _progress = 0);
    try {
      final paint = await _painter(recap, scene);
      final path = await renderVideo(
        exporter: _exporter,
        folder: await ref.read(videoFolderProvider)(),
        name: 'recap',
        length: recapLength,
        paint: (canvas, size, at) =>
            paint(canvas, size, at.inMicroseconds / 1e6),
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (!mounted) return null;
      return _video = FinishedVideo(
        path: path,
        width: videoWidth,
        height: videoHeight,
        stillAt: recapStill,
        activityId: null,
        activityName: name,
        format: ShareFormat.story,
        settings: recap.toJson(),
        tracked: _tracked(recap),
      );
    } finally {
      _progress = null;
      if (mounted) setState(() {});
    }
  }

  Future<({Uint8List png, int creation})> _makeImage(
    Recap recap,
    RecapScene scene,
    String name,
  ) async {
    if (_image case final image?) return image;
    final paint = await _painter(recap, scene);
    final recorder = ui.PictureRecorder();
    paint(
      Canvas(recorder),
      Size(videoWidth.toDouble(), videoHeight.toDouble()),
      recapStill.inMilliseconds / 1000,
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(videoWidth, videoHeight);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();
    final png = data!.buffer.asUint8List();
    final creation = await ref.read(creationRepositoryProvider).addPicture(
          png: png,
          width: videoWidth,
          height: videoHeight,
          activityId: null,
          activityName: name,
          format: ShareFormat.story.name,
          settings: recap.toJson(),
          now: ref.read(clockProvider)(),
        );
    return _image = (png: png, creation: creation);
  }

  /// As [FinishedVideo.run], for an image.
  Future<int?> _runImage(
    VideoAction action,
    Recap recap,
    ({Uint8List png, int creation}) image,
    ValueChanged<String> say,
  ) async {
    final l10n = context.l10n;
    final actions = ref.read(shareActionsProvider);
    final repo = ref.read(creationRepositoryProvider);
    final rate = ref.read(ratePromptProvider);
    ref.track(
      AnalyticsEvent.export,
      {'action': action.name, ..._tracked(recap)},
    );
    if (action == VideoAction.save) {
      await actions.saveToPhotos(
        image.png,
        name: 'run4share-${image.creation}',
      );
      await rate.recordSave();
      return image.creation;
    }
    final creation = await repo.watchById(image.creation).first;
    if (creation == null) return null;
    if (action == VideoAction.instagram) {
      await actions.copyText(storyHashtag);
      say(l10n.shareHashtagCopied(storyHashtag));
    }
    await actions.shareFile((await repo.file(creation)).path);
    return null;
  }

  Future<void> _run(VideoAction action, Recap recap, RecapData data) async {
    if (_busy != null) return;
    final l10n = context.l10n;
    final format = mapFormat(context, ref.read(unitsProvider));
    final scene = RecapScene(data, format);
    final name = recapName(recap, format);
    void say(String text) {
      if (mounted) setState(() => _message = text);
    }

    setState(() {
      _busy = action;
      _message = null;
    });
    try {
      int? saved;
      if (recap.video) {
        final video = await _makeVideo(recap, scene, name);
        if (video == null || !mounted) return;
        ref.read(newItemsProvider.notifier).used(recapNewId);
        saved = await video.run(ref, l10n, action, say: say);
      } else {
        final image = await _makeImage(recap, scene, name);
        if (!mounted) return;
        ref.read(newItemsProvider.notifier).used(recapNewId);
        saved = await _runImage(action, recap, image, say);
      }
      if (saved != null && mounted) {
        unawaited(context.push(AppRoutes.saved(saved)));
      }
    } on SaveException catch (e) {
      if (!mounted) return;
      ref.track(AnalyticsEvent.exportFailed, {'reason': e.failure.name});
      say(
        e.failure == SaveFailure.noAccess
            ? l10n.shareSaveNoAccess
            : l10n.shareSaveFailed,
      );
    } on Object catch (error) {
      // Leaving the screen cancels it: nothing to say then.
      if (!mounted) return;
      debugPrint('Recap failed: $error');
      ref.track(AnalyticsEvent.exportFailed, {'reason': 'recap'});
      say(recap.video ? l10n.videoFailed : l10n.recapImageFailed);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final recap = ref.watch(recapProvider);
    final data = recap == null ? null : ref.recapData(recap);
    // The watermark is in the file: make it again without.
    ref.listen(isProProvider, (_, __) {
      _video = null;
      _image = null;
    });
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) => BarOrRail(
          title: l10n.actionShare,
          body: recap == null || data == null || data.workouts.isEmpty
              ? const StageLoading()
              : VideoShareBody(
                  label: recapName(
                    recap,
                    mapFormat(context, ref.watch(unitsProvider)),
                  ),
                  // Still while the file is made: all the phone's power
                  // goes there.
                  preview: RecapView(recap: recap, playing: _progress == null),
                  ready: recap.video
                      ? l10n.videoReady(videoHeight, recapLength.inSeconds)
                      : l10n.recapImageReady,
                  progress: _progress,
                  message: _message,
                  busy: _busy,
                  made: _video != null || _image != null,
                  onAction: (action) => _run(action, recap, data),
                ),
        ),
      ),
    );
  }
}
