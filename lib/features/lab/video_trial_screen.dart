import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/share/share_actions.dart';
import 'package:run4share/features/share/share_screen.dart' show exportWidth;
import 'package:run4share/features/stickers/extra_sticker_view.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/video/overlay_image.dart';
import 'package:run4share/features/video/own_video.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/l10n/l10n.dart';

/// Where the trial's files go.
final videoTrialFolderProvider = Provider<Future<Directory> Function()>(
  (ref) => () async => await Directory(
        '${(await getTemporaryDirectory()).path}/video_trial',
      ).create(recursive: true),
);

/// Laboratory, phase 29's trial: does a clip with stickers come out right,
/// and how long does it take? Never in store builds, so English only.
class VideoTrialScreen extends ConsumerStatefulWidget {
  const VideoTrialScreen({super.key});

  @override
  ConsumerState<VideoTrialScreen> createState() => _VideoTrialScreenState();
}

class _VideoTrialScreenState extends ConsumerState<VideoTrialScreen> {
  final GlobalKey _boundary = GlobalKey();
  ShareFormat _format = ShareFormat.story;
  bool _sound = true;
  String? _clip;
  VideoInfo? _info;
  double? _progress;
  String? _result;
  String _report = '';

  late final VideoExporter _exporter = ref.read(videoExporterProvider);

  @override
  void dispose() {
    if (_progress != null) unawaited(_exporter.cancel());
    super.dispose();
  }

  Future<void> _pick() async {
    try {
      final path = await ref.read(pickVideoProvider)();
      if (path == null) return;
      final info = await _exporter.info(path);
      if (!mounted) return;
      setState(() {
        _clip = path;
        _info = info;
        _result = null;
        _report = '';
      });
    } on Object catch (error) {
      if (mounted) setState(() => _report = 'Could not open it: $error');
    }
  }

  Future<void> _export() async {
    final clip = _clip!;
    final info = _info!;
    setState(() {
      _progress = 0;
      _result = null;
      _report = '';
    });
    final watch = Stopwatch()..start();
    try {
      final folder = await ref.read(videoTrialFolderProvider)();
      final overlay = File('${folder.path}/overlay.png');
      await writeOverlay(_boundary, _format, overlay);
      final output = '${folder.path}/run4share-trial.mp4';
      final end = Duration(
        microseconds: math.min(
          info.duration.inMicroseconds,
          maxVideoLength.inMicroseconds,
        ),
      );
      await _exporter.export(
        VideoJob(
          input: clip,
          output: output,
          overlays: [VideoOverlay(overlay.path)],
          width: exportWidth,
          height: exportHeight(_format),
          start: Duration.zero,
          end: end,
          crop: centredCrop(
            width: info.width,
            height: info.height,
            ratio: _format.ratio,
          ),
          sound: _sound,
        ),
        onProgress: (p) {
          if (mounted && _progress != null) setState(() => _progress = p);
        },
      );
      watch.stop();
      final made = await _exporter.info(output);
      final bytes = File(output).lengthSync();
      final report = 'Done in ${_seconds(watch.elapsed)}\n'
          '${_describe(made)}, ${(bytes / 1e6).toStringAsFixed(1)} MB';
      debugPrint('Video trial: ${_describe(info)} -> $report');
      if (mounted) {
        setState(() {
          _result = output;
          _report = report;
        });
      }
    } on Object catch (error) {
      debugPrint('Video trial failed: $error');
      if (mounted) {
        setState(
          () => _report = 'Failed after ${_seconds(watch.elapsed)}: $error',
        );
      }
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  Future<void> _save() async {
    try {
      await ref.read(shareActionsProvider).saveVideo(_result!);
      if (mounted) setState(() => _report = '$_report\nSaved to Photos');
    } on Object catch (error) {
      if (mounted) setState(() => _report = '$_report\nNot saved: $error');
    }
  }

  static String _seconds(Duration d) =>
      '${(d.inMilliseconds / 1000).toStringAsFixed(1)} s';

  static String _describe(VideoInfo i) => [
        '${i.width} x ${i.height}',
        _seconds(i.duration),
        if (i.frameRate > 0) '${i.frameRate.round()} fps',
        if (i.hdr) 'HDR' else 'SDR',
        if (i.sound) 'sound' else 'no sound',
      ].join(', ');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final units = ref.watch(unitsProvider);
    final latest = ref
        .watch(activitiesProvider)
        .value
        ?.where((a) => (a.distance ?? 0) > 0)
        .firstOrNull;
    final activity = latest ??
        sampleActivityFor(
          SportKind.run,
          name: sportName(l10n, SportKind.run),
        );
    final data = stickerDataFor(
      activity,
      ActivityFormat(
        l10n: l10n,
        locale: Localizations.localeOf(context).toString(),
        units: units,
      ),
    );
    final busy = _progress != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Video trial')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            'Puts the stickers below on the first 15 seconds of a clip. '
            'Stats: ${activity.name}.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: ColoredBox(
              color: const Color(0xFF5B6B7A),
              child: SizedBox(
                width: 200,
                child: RepaintBoundary(
                  key: _boundary,
                  child: StoryCanvas(
                    format: _format,
                    // Clear: only the stickers go over the clip.
                    background: const SizedBox.expand(),
                    theme: themeById('big-distance'),
                    data: data,
                    placement: const StickerPlacement(center: Offset(0.5, 0.3)),
                    extras: [
                      if (activity.polyline != null)
                        CanvasItem(
                          id: 1,
                          placement: const StickerPlacement(
                            center: Offset(0.5, 0.7),
                          ),
                          child: ExtraStickerView(
                            kind: ExtraKind.route,
                            value: 'neon',
                            facts: StickerFacts(
                              activity: activity,
                              units: units,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<ShareFormat>(
            segments: [
              for (final f in ShareFormat.values)
                ButtonSegment(value: f, label: Text('${f.width}:${f.height}')),
            ],
            selected: {_format},
            onSelectionChanged:
                busy ? null : (s) => setState(() => _format = s.single),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Keep sound'),
            value: _sound,
            onChanged: busy ? null : (v) => setState(() => _sound = v),
          ),
          OutlinedButton(
            onPressed: busy ? null : _pick,
            child: const Text('Choose a video'),
          ),
          if (_info case final info?)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text('Clip: ${_describe(info)}', style: text.bodyMedium),
            ),
          if (busy) ...[
            LinearProgressIndicator(value: _progress),
            TextButton(onPressed: _exporter.cancel, child: const Text('Stop')),
          ] else
            FilledButton(
              onPressed: _clip == null ? null : _export,
              child: const Text('Make the video'),
            ),
          if (_report.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: SelectableText(_report, style: text.bodyMedium),
            ),
          if (_result case final result?) ...[
            OutlinedButton(
              onPressed: _save,
              child: const Text('Save to Photos'),
            ),
            OutlinedButton(
              onPressed: () => ref.read(shareActionsProvider).shareFile(result),
              child: const Text('Share'),
            ),
          ],
        ],
      ),
    );
  }
}
