import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/activities/strava_sync.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/depth/cut_out.dart';
import 'package:run4share/features/editor/photo_effect.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/share/share_action_button.dart';
import 'package:run4share/features/share/share_screen.dart'
    show exportPhotoMaxSide;
import 'package:run4share/features/stickers/sticker_facts.dart';
import 'package:run4share/features/video/finished_video.dart';
import 'package:run4share/features/video/loop_clock.dart';
import 'package:run4share/features/video/moving_canvas.dart';
import 'package:run4share/features/video/overlay_image.dart' show exportHeight;
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/features/video/video_motion.dart';
import 'package:run4share/features/video/video_render.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/l10n.dart';

/// The draft as a video, playing: a video template, or a photo whose
/// stickers move. Save and the share buttons make the MP4 the first time.
class VideoShareScreen extends ConsumerStatefulWidget {
  const VideoShareScreen({super.key});

  @override
  ConsumerState<VideoShareScreen> createState() => _VideoShareScreenState();
}

class _VideoShareScreenState extends ConsumerState<VideoShareScreen> {
  /// The stickers alone, on nothing, drawn over each frame of the file.
  final GlobalKey _stickers = GlobalKey();

  /// Where their motion is while the file is made.
  MotionLook _look = finishedLook;
  VideoAction? _busy;

  /// While the file is being made, 0 to 1.
  double? _progress;

  /// The finished file, for every button after the first.
  FinishedVideo? _video;
  Future<void>? _details;
  Future<Uint8List?>? _photo;

  /// How the last button ended, in the line above them: a snackbar would
  /// cover the buttons.
  String? _message;

  late final VideoExporter _exporter = ref.read(videoExporterProvider);

  @override
  void initState() {
    super.initState();
    final draft = ref.read(creationDraftProvider);
    if (draft != null) {
      _photo = ref
          .read(photoLibraryProvider)
          .preview(draft.photoId, maxSide: exportPhotoMaxSide);
    }
  }

  @override
  void dispose() {
    if (_progress != null) unawaited(_exporter.cancel());
    super.dispose();
  }

  /// Strava gives calories only with the activity's details, as in the
  /// editor. Waited for before the file is made; without them it's made
  /// with what there is.
  Future<void> _fetchDetails(Activity activity) async {
    try {
      await ref
          .read(stravaSyncProvider.notifier)
          .fetchDetails(activity)
          .timeout(const Duration(seconds: 10));
    } on Object catch (error) {
      debugPrint('Video details failed: $error');
    }
  }

  ActivityFormat _format() => ActivityFormat(
        l10n: context.l10n,
        locale: Localizations.localeOf(context).toString(),
        units: ref.read(unitsProvider),
      );

  /// The stickers as they look at [look], at the video's own size.
  Future<ui.Image> _drawStickers(MotionLook look) async {
    setState(() => _look = look);
    // Laid out and painted by then.
    await WidgetsBinding.instance.endOfFrame;
    final box =
        _stickers.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    return await box.toImage(pixelRatio: videoWidth / box.size.width);
  }

  /// The person in the photo, when the draft's depth needs them.
  ui.Image? _cutOut;

  Future<FinishedVideo?> _make(CreationDraft draft, Uint8List bytes) async {
    if (_video case final video?) return video;
    setState(() => _progress = 0);
    final scene = videoTemplateById(draft.sceneId);
    final timing = draft.timing;
    ui.Image? photo;
    ui.Image? stickers;
    MotionLook? drawn;
    try {
      await _details;
      final activity =
          await ref.read(activityRepositoryProvider).byId(draft.activityId);
      if (activity == null || !mounted) return null;
      final stats = SceneStats.of(activity, _format());
      final folder = await ref.read(videoFolderProvider)();
      if (scene == null) photo = await decodeImageFromList(bytes);
      if (!mounted) return null;
      final height = exportHeight(draft.format);
      final path = await renderVideo(
        exporter: _exporter,
        folder: folder,
        name: scene?.id ?? 'photo',
        height: height,
        // Behind a photo's stickers nothing moves.
        look: scene == null ? timing.at : null,
        prepare: (at) async {
          final look = timing.at(at);
          if (look == drawn) return;
          if (!mounted) throw const VideoException(VideoFailure.cancelled);
          final next = await _drawStickers(look);
          stickers?.dispose();
          stickers = next;
          drawn = look;
        },
        paint: (canvas, size, at) {
          final all = Offset.zero & size;
          final person = draft.depth.colourPop ? _cutOut : null;
          final filter = photoEffectFilter(
            person == null ? draft.effect : popEffect(draft.effect),
          );
          if (photo case final photo?) {
            final crop = draft.crop;
            void draw(ColorFilter? filter) => canvas.drawImageRect(
                  photo,
                  Rect.fromLTWH(
                    crop.left * photo.width,
                    crop.top * photo.height,
                    crop.width * photo.width,
                    crop.height * photo.height,
                  ),
                  all,
                  Paint()
                    ..filterQuality = FilterQuality.medium
                    ..colorFilter = filter,
                );
            draw(filter);
            if (person != null) {
              canvas.saveLayer(all, Paint());
              draw(null);
              paintWhole(
                canvas,
                size,
                person,
                Paint()..blendMode = BlendMode.dstIn,
              );
              canvas.restore();
            }
          } else {
            if (filter != null) {
              canvas.saveLayer(all, Paint()..colorFilter = filter);
            }
            paintVideoTemplate(
              canvas,
              size,
              scene!,
              at.inMicroseconds / 1e6,
              stats,
              watermark: false,
              figures: draft.sceneFigures,
            );
            if (filter != null) canvas.restore();
          }
          if (stickers case final stickers?) {
            // Rounding can leave it a pixel out.
            canvas.drawImageRect(
              stickers,
              Offset.zero &
                  Size(stickers.width.toDouble(), stickers.height.toDouble()),
              all,
              Paint()..filterQuality = FilterQuality.medium,
            );
          }
        },
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      return _video = FinishedVideo(
        path: path,
        width: videoWidth,
        height: height,
        stillAt: stillMoment,
        activity: activity,
        format: draft.format,
        settings: draft.toJson(),
        tracked: {
          'mode': scene == null ? 'photo_motion' : 'video',
          if (scene != null) 'template_id': scene.id,
          'theme_id': draft.sticker == null ? 'none' : draft.themeId,
          'format': draft.format.name,
          'extras_count': draft.extras.length,
          'effect': draft.effect.name,
          'which': timing.motion.name,
        },
      );
    } finally {
      photo?.dispose();
      stickers?.dispose();
      _progress = null;
      _look = finishedLook;
      if (mounted) setState(() {});
    }
  }

  Future<void> _run(
    VideoAction action,
    CreationDraft draft,
    Uint8List bytes,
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
      final video = await _make(draft, bytes);
      if (video == null || !mounted) return;
      await video.run(ref, l10n, action, say: say);
    } on Object catch (error) {
      // Leaving the screen cancels it: nothing to say then.
      if (!mounted) return;
      debugPrint('Video failed: $error');
      ref.track(AnalyticsEvent.exportFailed, {'reason': 'video'});
      say(l10n.videoFailed);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  /// What will be in the file. While it's made, the preview stands still:
  /// all the phone's power goes there.
  Widget _preview(CreationDraft draft, Activity activity, Uint8List bytes) {
    final isPro = ref.watch(isProProvider);
    final facts = ref.watch(stickerFactsProvider(draft.activityId));
    final format = _format();
    final scene = videoTemplateById(draft.sceneId);
    Widget canvas(MotionLook look, Widget? background) {
      final shown = stickersAt(draft, activity, format, facts, look);
      return StoryCanvas(
        format: draft.format,
        background: background ?? const SizedBox.expand(),
        effect: background == null ? PhotoEffect.none : draft.effect,
        cutOut: _cutOut,
        colourPop: background != null && draft.depth.colourPop,
        theme: themeById(draft.themeId),
        data: shown.data,
        themeOpacity: shown.theme,
        placement: draft.sticker,
        style: draft.style,
        extras: shown.extras,
        watermark: !isPro && scene == null,
        foreground: sceneMark(draft, watermark: !isPro),
      );
    }

    return Stack(
      children: [
        // Covered by the preview, but drawn.
        if (_progress != null)
          RepaintBoundary(key: _stickers, child: canvas(_look, null)),
        LoopClock(
          playing: _progress == null,
          builder: (context, moment) => LookBuilder(
            timing: draft.timing,
            moment: moment,
            builder: (context, look) => canvas(
              look,
              DraftBackground(
                draft: draft,
                bytes: bytes,
                stats: SceneStats.of(activity, format),
                moment: moment,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = ref.watch(creationDraftProvider);
    final activity = draft == null
        ? null
        : ref.watch(activityByIdProvider(draft.activityId)).value;
    ref
      ..watch(unitsProvider)
      // The watermark is in the file: make it again without.
      ..listen(isProProvider, (_, __) => _video = null);
    if (activity != null) _details ??= _fetchDetails(activity);
    final cutOut =
        draft != null && draft.usesDepth ? watchCutOut(ref, draft) : null;
    _cutOut = cutOut?.value;

    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          Widget button(
            VideoAction action,
            IconData icon,
            String label,
            Uint8List bytes,
          ) =>
              Expanded(
                child: ShareActionButton(
                  icon: icon,
                  label: label,
                  primary: action == VideoAction.save,
                  busy: _busy == action,
                  onTap:
                      _busy == null ? () => _run(action, draft!, bytes) : null,
                ),
              );
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(AppIcons.back, size: 30),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => context.pop(),
              ),
              title: Text(l10n.actionShare),
            ),
            body: draft == null || activity == null
                ? const Center(child: CircularProgressIndicator())
                : FutureBuilder(
                    future: _photo,
                    builder: (context, snapshot) {
                      final bytes = snapshot.data;
                      if (bytes == null || (cutOut?.isLoading ?? false)) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return SafeArea(
                        top: false,
                        child: Column(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Center(
                                  child: Semantics(
                                    image: true,
                                    label: videoTemplateById(draft.sceneId)
                                            ?.name ??
                                        activity.name,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.thumb,
                                      ),
                                      child: _preview(draft, activity, bytes),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xl,
                              ),
                              child: Column(
                                children: [
                                  SizedBox(
                                    height: 4,
                                    child: _progress == null
                                        ? null
                                        : LinearProgressIndicator(
                                            value: _progress,
                                          ),
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Semantics(
                                    liveRegion: _message != null,
                                    child: Text(
                                      switch (_progress) {
                                        final p? =>
                                          l10n.videoMaking((p * 100).floor()),
                                        null => _message ??
                                            l10n.videoReady(
                                              exportHeight(draft.format),
                                              draftVideoLength.inSeconds,
                                            ),
                                      },
                                      textAlign: TextAlign.center,
                                      style: _message == null
                                          ? theme.textTheme.bodySmall
                                          : theme.textTheme.titleSmall,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  button(
                                    VideoAction.save,
                                    AppIcons.download,
                                    l10n.shareSave,
                                    bytes,
                                  ),
                                  button(
                                    VideoAction.instagram,
                                    AppIcons.story,
                                    l10n.shareInstagram,
                                    bytes,
                                  ),
                                  button(
                                    VideoAction.more,
                                    AppIcons.moreHorizontal,
                                    l10n.shareMore,
                                    bytes,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
