import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_text.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/cropped_photo.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/share/share_screen.dart' show exportWidth;
import 'package:run4share/features/share/strava_steps_sheet.dart';
import 'package:run4share/features/stickers/extra_sticker_view.dart';
import 'package:run4share/features/stickers/sticker_facts.dart';
import 'package:run4share/features/video/clip_view.dart';
import 'package:run4share/features/video/finished_video.dart';
import 'package:run4share/features/video/open_clip.dart';
import 'package:run4share/features/video/overlay_image.dart';
import 'package:run4share/features/video/own_video.dart';
import 'package:run4share/features/video/own_video_frame.dart';
import 'package:run4share/features/video/own_video_moment_screen.dart';
import 'package:run4share/features/video/stat_sticker.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/features/video/video_motion.dart';
import 'package:run4share/features/video/video_render.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';

/// Own video, the end: makes the MP4 straight away, then plays it and
/// offers to save or share it.
class OwnVideoFinishScreen extends ConsumerStatefulWidget {
  const OwnVideoFinishScreen({super.key});

  @override
  ConsumerState<OwnVideoFinishScreen> createState() =>
      _OwnVideoFinishScreenState();
}

class _OwnVideoFinishScreenState extends ConsumerState<OwnVideoFinishScreen> {
  final GlobalKey _overlay = GlobalKey();

  /// The clip's first frame, under the stickers while it's made: a player
  /// would compete with the export for the phone's decoder.
  Uint8List? _still;
  bool _started = false;
  bool _making = false;
  double _progress = 0;
  bool _failed = false;
  FinishedVideo? _video;

  /// Whose stats are on it.
  Activity? _activity;
  bool _busy = false;
  String? _message;

  /// Which picture of the stickers is drawn.
  OverlayMoment _moment = (from: Duration.zero, look: finishedLook);

  late final VideoExporter _exporter = ref.read(videoExporterProvider);

  @override
  void dispose() {
    if (_making) unawaited(_exporter.cancel());
    super.dispose();
  }

  /// One picture of the stickers for each time they change.
  Future<List<VideoOverlay>> _drawStickers(
    OwnVideo own,
    List<OverlayMoment> moments,
    Directory folder,
  ) async {
    final overlays = <VideoOverlay>[];
    for (final (i, moment) in moments.indexed) {
      if (!mounted) return overlays;
      setState(() {
        _moment = moment;
        _progress = _drawing(moments) * i / moments.length;
      });
      // Laid out and painted by then.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return overlays;
      final file = File('${folder.path}/stickers-$i.png');
      await writeOverlay(_overlay, own.format, file);
      overlays.add(VideoOverlay(file.path, moment.from));
    }
    return overlays;
  }

  /// The part of the progress ring for drawing the stickers.
  static double _drawing(List<OverlayMoment> moments) => switch (moments) {
        [_] => 0,
        List(length: < 20) => 0.2,
        _ => 0.4,
      };

  Future<void> _make(OwnVideo own, Activity activity) async {
    final folderOf = ref.read(videoFolderProvider);
    setState(() {
      _making = true;
      _failed = false;
      _progress = 0;
    });
    try {
      if (_still == null) await _loadStill(own);
      final folder = await folderOf();
      if (folder.existsSync()) folder.deleteSync(recursive: true);
      folder.createSync(recursive: true);
      final timing = own.timing;
      final moments = overlayMoments(own);
      final overlays = await _drawStickers(own, moments, folder);
      if (!mounted) return;
      final output = '${folder.path}/run4share.mp4';
      await _exporter.export(
        VideoJob(
          input: own.path,
          output: output,
          overlays: overlays,
          fade: timing.motion == VideoMotion.fadeIn
              ? timing.length
              : Duration.zero,
          behindClouds: own.clouds,
          width: exportWidth,
          height: exportHeight(own.format),
          start: own.start,
          end: own.end,
          crop: own.crop,
          sound: own.hasSound,
        ),
        onProgress: (p) {
          if (!mounted || !_making) return;
          final before = _drawing(moments);
          setState(() => _progress = before + (1 - before) * p);
        },
      );
      if (!mounted) return;
      _activity = activity;
      _video = FinishedVideo(
        path: output,
        width: exportWidth,
        height: exportHeight(own.format),
        // With all the stats on it.
        stillAt: timing.end,
        activityId: activity.id,
        activityName: activity.name,
        format: own.format,
        settings: {
          'ownVideo': true,
          if (own.moves) 'motion': timing.motion.name,
          if (own.clouds) 'clouds': true,
        },
        tracked: {
          'mode': 'own_video',
          'format': own.format.name,
          'effect': timing.motion.name,
          'which': own.clouds ? 'clouds' : 'plain',
          'extras_count': own.stickers?.length ?? 0,
        },
      );
    } on Object catch (error) {
      // Leaving the screen cancels it: nothing to say then.
      if (!mounted) return;
      debugPrint('Own video failed: $error');
      ref.track(AnalyticsEvent.exportFailed, {'reason': 'own_video'});
      _failed = true;
    } finally {
      _making = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _loadStill(OwnVideo own) async {
    try {
      final still = await _exporter.thumbnails(
        own.path,
        [own.start],
        height: 1280,
        exact: true,
      );
      if (mounted) setState(() => _still = still.single);
    } on Object catch (error) {
      // Only what's behind the progress ring.
      debugPrint('No still: $error');
    }
  }

  Future<void> _run(VideoAction action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      void say(String text) {
        if (mounted) setState(() => _message = text);
      }

      final activity = _activity!;
      final saved = await _video!.run(
        ref,
        context.l10n,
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
      debugPrint('Own video not shared: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The picker again, then back to "Choose the moment" with the new clip
  /// and the same stickers.
  Future<void> _another(int activityId) async {
    if (_busy) return;
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    try {
      final path = await ref.read(pickVideoProvider)();
      if (path == null || !mounted) return;
      final opened = await openClip(
        context,
        ref,
        activityId: activityId,
        path: path,
        from: 'another',
      );
      if (!opened || !mounted) return;
      // Past the stats.
      navigator.popUntil(
        (route) => route.settings.name == AppRoutes.ownVideoMoment,
      );
    } on Object catch (error) {
      debugPrint('Video picker failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final own = ref.watch(ownVideoProvider);
    final id = own?.activityId ?? 0;
    final activity = ref.watch(activityByIdProvider(id)).value;
    final facts = ref.watch(stickerFactsProvider(id));
    final ready = own != null && activity != null && facts != null;
    if (ready && !_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_make(own, activity));
      });
    }
    return OwnVideoFrame(
      title: _video == null ? l10n.ownVideoMaking : l10n.ownVideoDone,
      stage: ready ? _stage(own, activity, facts) : null,
      panel: (context) => !ready
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _video != null
                    ? _done(context, own)
                    : _failed
                        ? _retry(context, own, activity)
                        : _wait(context),
              ),
            ),
    );
  }

  Widget _stage(
    OwnVideo own,
    Activity activity,
    StickerFacts facts,
  ) {
    final l10n = context.l10n;
    final format = ActivityFormat(
      l10n: l10n,
      locale: Localizations.localeOf(context).toString(),
      units: ref.watch(unitsProvider),
    );
    final whole = videoStickerData(facts, format);
    final stickers = own.stickers ?? const <VideoSticker>[];
    final data = countedStickerData(
      whole,
      activity,
      format,
      countingMetric(stickers, whole),
      _moment.look.count,
    );
    return AspectRatio(
      aspectRatio: own.format.ratio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: _video != null
            // The file itself, as it will be posted.
            ? ref.watch(clipViewProvider)(VideoClip(_video!.path))
            : Stack(
                fit: StackFit.expand,
                children: [
                  if (_still case final still?)
                    CropBox(
                      crop: own.crop,
                      child: Image.memory(still, fit: BoxFit.fill),
                    )
                  else
                    const ColoredBox(color: Color(0xFF26241F)),
                  RepaintBoundary(
                    key: _overlay,
                    child: StoryCanvas(
                      format: own.format,
                      watermark: !ref.watch(isProProvider),
                      // Clear: only the stickers go over the clip.
                      background: const SizedBox.expand(),
                      extras: videoItems(
                        l10n,
                        stickers,
                        data,
                        facts,
                        _moment.look,
                      ),
                    ),
                  ),
                  const ColoredBox(color: Color(0x990D0C0A)),
                  if (!_failed) Center(child: _Ring(progress: _progress)),
                ],
              ),
      ),
    );
  }

  List<Widget> _wait(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return [
      Text(context.l10n.ownVideoAdding, style: text.titleMedium),
      const SizedBox(height: AppSpacing.sm),
      Text(context.l10n.ownVideoKeepOpen, style: text.bodyMedium),
    ];
  }

  List<Widget> _retry(BuildContext context, OwnVideo own, Activity activity) =>
      [
        Text(
          context.l10n.videoFailed,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: context.l10n.actionTryAgain,
          onPressed: () => _make(own, activity),
        ),
      ];

  List<Widget> _done(BuildContext context, OwnVideo own) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final length = l10n.ownVideoSeconds(wholeSeconds(own.length));
    return [
      Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: Color(0xFF007D37),
              shape: BoxShape.circle,
            ),
            child: const Icon(AppIcons.check, size: 18, color: Colors.white),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                _message ??
                    (own.hasSound
                        ? l10n.ownVideoReadySound(length)
                        : l10n.ownVideoReady(length)),
                style: theme.textTheme.titleMedium,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      AppButton(
        label: l10n.shareInstagram,
        icon: AppIcons.story,
        onPressed: _busy ? null : () => _run(VideoAction.instagram),
      ),
      const SizedBox(height: AppSpacing.md),
      Row(
        children: [
          Expanded(
            flex: 3,
            child: AppButton(
              label: l10n.shareSave,
              icon: AppIcons.download,
              variant: AppButtonVariant.secondary,
              onPressed: _busy ? null : () => _run(VideoAction.save),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 2,
            child: AppButton(
              label: l10n.shareMore,
              icon: AppIcons.moreHorizontal,
              variant: AppButtonVariant.secondary,
              onPressed: _busy ? null : () => _run(VideoAction.more),
            ),
          ),
        ],
      ),
      if (_activity case final activity?
          when activity.source == ActivitySource.strava &&
              activity.sourceId != null) ...[
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: l10n.shareStrava,
          icon: AppIcons.upload,
          variant: AppButtonVariant.secondary,
          onPressed: _busy ? null : () => _run(VideoAction.strava),
        ),
      ],
      const SizedBox(height: AppSpacing.sm),
      TextButton(
        onPressed: _busy ? null : () => _another(own.activityId),
        child: Text(l10n.ownVideoAnother),
      ),
    ];
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: 82,
        child: Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: progress,
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              color: Colors.white,
              backgroundColor: const Color(0xFF6B6762),
            ),
            Center(
              child: Text(
                '${(progress * 100).floor()}%',
                textScaler: TextScaler.noScaling,
                style: AppText.stickerValue.copyWith(
                  fontSize: 24,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      );
}
