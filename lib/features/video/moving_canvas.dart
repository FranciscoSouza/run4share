import 'package:flutter/foundation.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/create/cropped_photo.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/stickers/extra_sticker_view.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_motion.dart';
import 'package:run4share/features/video/video_template_view.dart';
import 'package:run4share/features/video/video_templates.dart';

/// The draft's stickers at one moment of its motion. Every figure of the
/// theme that can runs up together; the extra stickers come after.
({StickerData data, double theme, List<CanvasItem> extras}) stickersAt(
  CreationDraft draft,
  Activity activity,
  ActivityFormat format,
  StickerFacts? facts,
  MotionLook look,
) {
  var data = stickerDataFor(activity, format);
  final theme = draft.sticker == null ? null : themeById(draft.themeId);
  final counting = [
    if (theme != null)
      for (final m in [...theme.metrics, ...theme.optional])
        if (countingMetrics.contains(m) && data.has(m)) m,
  ];
  for (final metric in counting) {
    data = countedStickerData(data, activity, format, metric, look.count);
  }
  return (
    data: data,
    // With nothing to count, it fades in.
    theme: look.all * (counting.isEmpty ? look.count : 1),
    extras: facts == null
        ? const []
        : extraItems(
            draft,
            facts,
            opacity: look.all * (theme == null ? look.count : look.others),
          ),
  );
}

/// What's behind the draft's stickers: the cropped photo, or the video
/// template's scene at [moment].
class DraftBackground extends StatelessWidget {
  const DraftBackground({
    required this.draft,
    required this.bytes,
    required this.stats,
    required this.moment,
    super.key,
  });

  final CreationDraft draft;
  final Uint8List bytes;
  final SceneStats stats;
  final ValueListenable<Duration> moment;

  @override
  Widget build(BuildContext context) => switch (videoTemplateById(
        draft.sceneId,
      )) {
        final scene? => RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: SceneViewPainter(
                template: scene,
                stats: stats,
                // Over the stickers: see [SceneMark].
                watermark: false,
                moment: moment,
                figures: draft.sceneFigures,
              ),
            ),
          ),
        null => CroppedPhoto(
            bytes: bytes,
            crop: draft.crop,
            aspectRatio: draft.format.ratio,
          ),
      };
}

/// A scene's watermark, where that scene has room for it.
class SceneMark extends CustomPainter {
  const SceneMark(this.template);

  final VideoTemplate template;

  @override
  void paint(Canvas canvas, Size size) =>
      paintSceneMark(canvas, size, template);

  @override
  bool shouldRepaint(SceneMark old) => old.template != template;
}

/// [StoryCanvas.foreground] for [draft]: a scene's own watermark.
Widget? sceneMark(CreationDraft draft, {required bool watermark}) =>
    switch (videoTemplateById(draft.sceneId)) {
      final scene? when watermark => CustomPaint(painter: SceneMark(scene)),
      _ => null,
    };

/// Builds again only when the motion of the stickers changes, not for
/// every frame of [moment].
class LookBuilder extends StatefulWidget {
  const LookBuilder({
    required this.timing,
    required this.moment,
    required this.builder,
    super.key,
  });

  /// Null: everything is there.
  final MotionTiming? timing;
  final ValueListenable<Duration> moment;
  final Widget Function(BuildContext context, MotionLook look) builder;

  @override
  State<LookBuilder> createState() => _LookBuilderState();
}

class _LookBuilderState extends State<LookBuilder> {
  late MotionLook _look = _now();

  MotionLook _now() => widget.timing?.at(widget.moment.value) ?? finishedLook;

  @override
  void initState() {
    super.initState();
    widget.moment.addListener(_tick);
  }

  @override
  void didUpdateWidget(LookBuilder old) {
    super.didUpdateWidget(old);
    if (old.moment != widget.moment) {
      old.moment.removeListener(_tick);
      widget.moment.addListener(_tick);
    }
    _look = _now();
  }

  @override
  void dispose() {
    widget.moment.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    final look = _now();
    if (look != _look) setState(() => _look = look);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _look);
}
