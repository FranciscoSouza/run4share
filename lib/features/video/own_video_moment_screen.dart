import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/create/cropped_photo.dart';
import 'package:run4share/features/video/clip_view.dart';
import 'package:run4share/features/video/own_video.dart';
import 'package:run4share/features/video/own_video_frame.dart';
import 'package:run4share/features/video/trim_strip.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/pills.dart';

/// The most the strip shows at once: longer clips get a slider for where
/// in the clip it is, so trimming stays precise.
const stripLength = Duration(minutes: 1);

/// "1:04".
String clock(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// Own video, step 2: which seconds, which shape, which part of the
/// picture, with sound or not.
class OwnVideoMomentScreen extends ConsumerStatefulWidget {
  const OwnVideoMomentScreen({super.key});

  @override
  ConsumerState<OwnVideoMomentScreen> createState() =>
      _OwnVideoMomentScreenState();
}

class _OwnVideoMomentScreenState extends ConsumerState<OwnVideoMomentScreen> {
  static const _pictures = 10;

  /// The clip the strip's pictures belong to.
  String? _path;
  List<Uint8List> _strip = const [];
  Duration _from = Duration.zero;

  /// The moment shown while an end is dragged.
  Duration? _hold;

  Offset _startFocal = Offset.zero;
  Offset _startCentre = Offset.zero;
  double _startZoom = 1;

  Duration _to(OwnVideo video) {
    final end = _from + stripLength;
    return end < video.info.duration ? end : video.info.duration;
  }

  Future<void> _loadStrip(OwnVideo video) async {
    final from = _from;
    final step = (_to(video) - from) ~/ _pictures;
    try {
      final strip = await ref.read(videoExporterProvider).thumbnails(
            video.path,
            [for (var i = 0; i < _pictures; i++) from + step * i + step ~/ 2],
            height: 160,
          );
      if (!mounted || _path != video.path || _from != from) return;
      setState(() => _strip = strip);
    } on Object catch (error) {
      // Trimming works without the pictures.
      debugPrint('No strip: $error');
    }
  }

  void _next(OwnVideo video) {
    ref.track(AnalyticsEvent.formatChosen, {
      'format': video.format.name,
      'mode': 'own_video',
    });
    unawaited(context.push(AppRoutes.ownVideoStats));
  }

  /// A long clip's slider: the strip moves there and the window with it.
  void _goTo(OwnVideo video, Duration from) {
    final moved = from - _from;
    setState(() {
      _from = from;
      _hold = video.start + moved;
    });
    ref
        .read(ownVideoProvider.notifier)
        .trim(video.start + moved, video.end + moved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final video = ref.watch(ownVideoProvider);
    if (video != null && video.path != _path) {
      // The first time, or "Use another video".
      _path = video.path;
      _from = Duration.zero;
      _strip = const [];
      _hold = null;
      unawaited(_loadStrip(video));
    }
    final notifier = ref.read(ownVideoProvider.notifier);
    return OwnVideoFrame(
      title: l10n.ownVideoMoment,
      action: AppPill(
        label: l10n.actionNext,
        onPressed: video == null ? null : () => _next(video),
      ),
      stage: video == null ? null : _stage(video, notifier),
      panel: (context) => video == null
          ? const SizedBox.shrink()
          : _panel(context, video, notifier),
    );
  }

  Widget _stage(OwnVideo video, OwnVideoNotifier notifier) {
    final l10n = context.l10n;
    final sound = video.sound ? l10n.ownVideoSoundOn : l10n.ownVideoSoundOff;
    return AspectRatio(
      aspectRatio: video.format.ratio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onScaleStart: (d) {
                  _startFocal = d.localFocalPoint;
                  _startCentre = video.crop.center;
                  _startZoom = notifier.zoom;
                },
                onScaleUpdate: (d) {
                  final zoom = (_startZoom * d.scale).clamp(1.0, 4.0);
                  // The picture follows the fingers.
                  final moved = d.localFocalPoint - _startFocal;
                  final crop = ref.read(ownVideoProvider)!.crop;
                  notifier.crop(
                    _startCentre -
                        Offset(
                          moved.dx / box.maxWidth * crop.width,
                          moved.dy / box.maxHeight * crop.height,
                        ),
                    zoom,
                  );
                },
                child: CropBox(
                  crop: video.crop,
                  child: ref.watch(clipViewProvider)(
                    VideoClip(
                      video.path,
                      start: video.start,
                      end: video.end,
                      hold: _hold,
                      sound: video.sound,
                    ),
                  ),
                ),
              ),
              if (video.info.sound)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0x990D0C0A),
                      foregroundColor: Colors.white,
                    ),
                    icon: Icon(
                      video.sound ? AppIcons.soundOn : AppIcons.soundOff,
                      size: 20,
                    ),
                    tooltip: sound,
                    onPressed: () => notifier.setSound(on: !video.sound),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _panel(
    BuildContext context,
    OwnVideo video,
    OwnVideoNotifier notifier,
  ) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final bold = text.bodyMedium?.copyWith(fontWeight: FontWeight.w600);
    final total = video.info.duration;
    final last = total - stripLength;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.ownVideoRange(
                    clock(video.start),
                    // Start plus the length shown beside it, so the two
                    // always add up.
                    clock(
                      Duration(
                        seconds: video.start.inSeconds +
                            wholeSeconds(video.end - video.start),
                      ),
                    ),
                  ),
                  style: bold,
                ),
              ),
              Text(
                l10n.ownVideoSeconds(wholeSeconds(video.length)),
                style: bold,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            // Room for the bars at both ends.
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TrimStrip(
              pictures: _strip,
              from: _from,
              to: _to(video),
              start: video.start,
              end: video.end,
              shortest: total < minVideoLength ? total : minVideoLength,
              startLabel: l10n.ownVideoStart,
              endLabel: l10n.ownVideoEnd,
              describe: clock,
              onChanged: (part, start, end) {
                setState(() => _hold = part == TrimPart.end ? end : start);
                notifier.trim(start, end);
              },
              onDone: () => setState(() => _hold = null),
            ),
          ),
          if (last > Duration.zero)
            Slider(
              value: _from.inMilliseconds.toDouble(),
              max: last.inMilliseconds.toDouble(),
              label: l10n.ownVideoPlace,
              semanticFormatterCallback: (v) => '${l10n.ownVideoPlace}, '
                  '${clock(Duration(milliseconds: v.round()))}',
              onChanged: (v) => _goTo(video, Duration(milliseconds: v.round())),
              onChangeEnd: (_) {
                setState(() => _hold = null);
                unawaited(_loadStrip(ref.read(ownVideoProvider)!));
              },
            ),
          const SizedBox(height: AppSpacing.lg),
          SegmentedButton<ShareFormat>(
            showSelectedIcon: false,
            segments: [
              for (final f in ShareFormat.values)
                ButtonSegment(value: f, label: Text('${f.width}:${f.height}')),
            ],
            selected: {video.format},
            onSelectionChanged: (s) => notifier.setFormat(s.single),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.ownVideoCropHint, style: text.bodySmall),
        ],
      ),
    );
  }
}

/// Seconds as said to the user, at least 1.
int wholeSeconds(Duration d) {
  final seconds = (d.inMilliseconds / 1000).round();
  return seconds < 1 ? 1 : seconds;
}
