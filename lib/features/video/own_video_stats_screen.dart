import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/activities/strava_sync.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/create/cropped_photo.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/editor/style_panels.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/privacy/route_privacy_sheet.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/stickers/sticker_catalogue.dart';
import 'package:run4share/features/stickers/sticker_facts.dart';
import 'package:run4share/features/video/clip_view.dart';
import 'package:run4share/features/video/motion_panel.dart';
import 'package:run4share/features/video/own_video.dart';
import 'package:run4share/features/video/own_video_frame.dart';
import 'package:run4share/features/video/stat_sticker.dart';
import 'package:run4share/features/video/video_motion.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/new_badge.dart';
import 'package:run4share/shared/widgets/pills.dart';
import 'package:run4share/shared/widgets/pro_badge.dart';

/// Own video, step 3: which stats are on the clip, where and in which
/// colour.
class OwnVideoStatsScreen extends ConsumerStatefulWidget {
  const OwnVideoStatsScreen({super.key});

  @override
  ConsumerState<OwnVideoStatsScreen> createState() =>
      _OwnVideoStatsScreenState();
}

class _OwnVideoStatsScreenState extends ConsumerState<OwnVideoStatsScreen>
    with SingleTickerProviderStateMixin {
  VideoStat? _selected;

  /// The selected sticker's open style panel.
  StickerTool? _tool;
  bool _detailsAsked = false;
  bool _motion = false;

  /// Where the motion is. The stickers are only drawn again when it
  /// changes.
  final ValueNotifier<MotionLook> _shown = ValueNotifier(finishedLook);

  /// How far into the kept part the clip is.
  final ValueNotifier<Duration> _head = ValueNotifier(Duration.zero);

  /// The playing picture, for what passes in front of the stickers.
  final ValueNotifier<Widget?> _picture = ValueNotifier(null);

  /// The player says where it is about ten times a second: too few to
  /// watch a figure run, so the time in between is counted here.
  late final Ticker _ticker = createTicker(_tick);
  final Stopwatch _since = Stopwatch();
  Duration _told = Duration.zero;
  int _replay = 0;

  @override
  void dispose() {
    _ticker.dispose();
    _shown.dispose();
    _head.dispose();
    _picture.dispose();
    super.dispose();
  }

  void _onPosition(Duration at) {
    final video = ref.read(ownVideoProvider);
    if (video == null || !mounted) return;
    _told = at - video.start;
    _since
      ..reset()
      ..start();
    _moveTo(_told, video);
    final running = _motion || video.timing.motion != VideoMotion.still;
    if (running && !_ticker.isActive) _ticker.start();
    if (!running && _ticker.isActive) _ticker.stop();
  }

  void _tick(Duration _) {
    final video = ref.read(ownVideoProvider);
    // Nothing heard for a while: the clip stands still.
    if (video == null || _since.elapsedMilliseconds > 300) {
      _ticker.stop();
      return;
    }
    _moveTo(_told + _since.elapsed, video);
  }

  void _moveTo(Duration at, OwnVideo video) {
    final to = at < Duration.zero
        ? Duration.zero
        : (at > video.length ? video.length : at);
    // Counted a little too far: wait for the clip instead of going back.
    final ahead = _head.value - to;
    if (ahead > Duration.zero && ahead < const Duration(milliseconds: 250)) {
      return;
    }
    _head.value = to;
    _showAt(to, video);
  }

  void _showAt(Duration at, OwnVideo video) =>
      _shown.value = video.timing.at(at);

  /// Plays the clip from the start, to see the change.
  void _changeMotion(String what, String value, VoidCallback change) {
    change();
    ref
      ..track(AnalyticsEvent.videoMotion, {'what': what, 'value': value})
      ..read(newItemsProvider.notifier).used(videoMotionNewId);
    _again();
  }

  void _again() {
    final video = ref.read(ownVideoProvider);
    if (video == null) return;
    _since
      ..stop()
      ..reset();
    _told = Duration.zero;
    _head.value = Duration.zero;
    _showAt(Duration.zero, video);
    setState(() => _replay++);
  }

  void _surfaceUsed(String value) {
    ref
      ..track(AnalyticsEvent.stickerStyle, {
        'what': 'surface',
        'value': value,
        'from': 'own_video',
      })
      ..read(newItemsProvider.notifier).used(surfaceNewId);
  }

  void _openMotion({required bool on}) {
    _select(null);
    setState(() => _motion = on);
  }

  /// True: the Pro screen. False: [free] instead. Null: neither.
  Future<bool?> _askPro({
    required String feature,
    required String title,
    required String body,
    required String free,
  }) {
    ref.track(AnalyticsEvent.proGate, {'feature': feature});
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(free),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.editorProStickersSeePro),
          ),
        ],
      ),
    );
  }

  Future<void> _share() async {
    _select(null);
    final hasRoute = ref
            .read(ownVideoProvider)
            ?.stickers
            ?.any((s) => s.stat == VideoStat.route) ??
        false;
    if (hasRoute) {
      final open = !ref.read(routePrivacyProvider).asked;
      if (!await askRoutePrivacy(context, ref) || !mounted) return;
      // Just hidden: seen on the video before it's shared.
      if (open && ref.read(routePrivacyProvider).hide) return;
    }
    final l10n = context.l10n;
    final moves = ref.read(ownVideoProvider)?.moves ?? false;
    final surface = ref.read(ownVideoProvider)?.onSurface ?? false;
    if ((moves || surface) && !ref.read(isProProvider)) {
      final seePro = surface
          ? await _askPro(
              feature: 'video:surface',
              title: l10n.surfaceProTitle,
              body: l10n.surfaceProBody,
              free: l10n.surfaceWithout,
            )
          : await _askPro(
              feature: 'video:motion',
              title: l10n.videoMotionProTitle,
              body: l10n.videoMotionProBody,
              free: l10n.videoMotionWithout,
            );
      if (seePro == null || !mounted) return;
      if (seePro) {
        unawaited(context.push(AppRoutes.pro));
      } else if (surface) {
        // Shown before it's shared, as below.
        ref.read(ownVideoProvider.notifier).flatten();
      } else {
        // Shown before it's shared: the video changes.
        ref.read(ownVideoProvider.notifier)
          ..setMotion(VideoMotion.still)
          ..setClouds(on: false);
        _again();
      }
      return;
    }
    ref.track(AnalyticsEvent.shareOpen, {'mode': 'own_video'});
    unawaited(context.push(AppRoutes.ownVideoFinish));
  }

  void _select(VideoStat? stat) => setState(() {
        if (stat != _selected) _tool = null;
        if (stat != null) _motion = false;
        _selected = stat;
      });

  void _toggle(VideoStat stat, {required bool on}) {
    if (!on && !stat.isFree && !ref.read(isProProvider)) {
      ref.track(AnalyticsEvent.proGate, {'feature': 'video:${stat.name}'});
      unawaited(context.push(AppRoutes.pro));
      return;
    }
    ref
      ..track(
        on ? AnalyticsEvent.stickerRemoved : AnalyticsEvent.stickerAdded,
        {'kind': stat.name, 'mode': 'own_video'},
      )
      ..read(ownVideoProvider.notifier).toggle(stat);
    if (on && stat == _selected) _select(null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final video = ref.watch(ownVideoProvider);
    final id = video?.activityId ?? 0;
    final activity = ref.watch(activityByIdProvider(id)).value;
    final facts = ref.watch(stickerFactsProvider(id));
    if (activity != null && !_detailsAsked) {
      // Splits and heart rate over time come with Strava's details.
      _detailsAsked = true;
      unawaited(ref.read(stravaSyncProvider.notifier).fetchDetails(activity));
    }
    if (video == null || activity == null || facts == null) {
      return OwnVideoFrame(
        title: '',
        stage: null,
        panel: (_) => const SizedBox.shrink(),
      );
    }
    final format = ActivityFormat(
      l10n: l10n,
      locale: Localizations.localeOf(context).toString(),
      units: ref.watch(unitsProvider),
    );
    final whole = videoStickerData(facts, format);
    final available = {
      for (final stat in VideoStat.values)
        if (stat.availableIn(whole, facts)) stat,
    };
    final notifier = ref.read(ownVideoProvider.notifier);
    if (video.stickers == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) notifier.addFirst(available);
      });
    }
    final stickers = video.stickers ?? const <VideoSticker>[];
    final selected = stickers.where((s) => s.stat == _selected).firstOrNull;

    return OwnVideoFrame(
      title: activity.name,
      action: AppPill(
        label: l10n.actionShare,
        icon: AppIcons.share,
        onPressed: _share,
      ),
      stage: ValueListenableBuilder(
        valueListenable: _shown,
        builder: (context, shown, clip) {
          // While one is moved or coloured, all of them are there.
          final look = _selected == null ? shown : finishedLook;
          final figures = countedStickerData(
            whole,
            activity,
            format,
            countingMetric(stickers, whole),
            look.count,
          );
          return StoryCanvas(
            format: video.format,
            watermark: !ref.watch(isProProvider),
            background: clip!,
            extras: videoItems(l10n, stickers, figures, facts, look),
            foreground: video.clouds
                ? _Clouds(picture: _picture, crop: video.crop)
                : null,
            editable: true,
            selected: _selected,
            activeTool: _tool,
            handleLabels: HandleLabels(
              rotate: l10n.editorRotate,
              resize: l10n.editorResize,
              remove: l10n.editorRemove,
              textColour: l10n.editorTextColour,
              surface: l10n.surfaceTitle,
            ),
            onSelect: (id) => _select(id as VideoStat?),
            onTool: (_, tool) =>
                setState(() => _tool = _tool == tool ? null : tool),
            onPlacement: (id, placement) =>
                notifier.place(id as VideoStat, placement),
            onRemove: (id) => _toggle(id as VideoStat, on: true),
          );
        },
        child: CropBox(
          crop: video.crop,
          child: ref.watch(clipViewProvider)(
            VideoClip(
              video.path,
              start: video.start,
              end: video.end,
              sound: video.sound,
              onPosition: _onPosition,
              again: _picture,
              replay: _replay,
            ),
          ),
        ),
      ),
      panel: (context) => switch (_tool) {
        StickerTool.surface when selected != null => SurfacePanel(
            surface: selected.placement.surface,
            isPro: ref.watch(isProProvider),
            onLook: (look) {
              notifier.setSurface(
                selected.stat,
                selected.placement.surface.copyWith(look: look),
              );
              _surfaceUsed(look.name);
            },
            onAngles: (surface) => notifier.setSurface(selected.stat, surface),
            onAnglesDone: () => _surfaceUsed('angles'),
            onClose: () => setState(() => _tool = null),
          ),
        StickerTool.textColour when selected != null => TextColourPanel(
            selected: selected.colour ??
                switch (selected.stat.kind) {
                  final kind? => defaultColour(kind, selected.stat.value),
                  null => StickerColour.white,
                },
            onChoose: (colour) {
              notifier.setColour(selected.stat, colour);
              ref.track(AnalyticsEvent.stickerStyle, {
                'what': 'colour',
                'value': colour.name,
              });
            },
            onClose: () => setState(() => _tool = null),
          ),
        _ => _motion
            ? MotionPanel(
                timing: video.timing,
                length: video.length,
                clouds: video.clouds,
                newId: videoMotionNewId,
                head: _head,
                isPro: ref.watch(isProProvider),
                onMotion: (motion) => _changeMotion(
                  'motion',
                  motion.name,
                  () => notifier.setMotion(motion),
                ),
                onAppear: notifier.setAppear,
                onAppearDone: _again,
                onClouds: ({required on}) => _changeMotion(
                  'clouds',
                  on ? 'on' : 'off',
                  () => notifier.setClouds(on: on),
                ),
                onClose: () => _openMotion(on: false),
              )
            : _StatButtons(
                motion: motionName(l10n, video),
                onMotion: () => _openMotion(on: true),
                stats: [
                  for (final stat in VideoStat.values)
                    if (available.contains(stat)) stat,
                ],
                on: {for (final s in stickers) s.stat},
                name: (stat) => videoStatName(l10n, stat, whole),
                isPro: ref.watch(isProProvider),
                onTap: _toggle,
              ),
      },
    );
  }
}

/// "Your stats": one button per stat the activity has, white when it's on
/// the video.
class _StatButtons extends StatelessWidget {
  const _StatButtons({
    required this.stats,
    required this.on,
    required this.name,
    required this.isPro,
    required this.onTap,
    required this.onMotion,
    this.motion,
  });

  /// The motion chosen; null: none.
  final String? motion;
  final VoidCallback onMotion;

  final List<VideoStat> stats;
  final Set<VideoStat> on;
  final String Function(VideoStat) name;
  final bool isPro;
  final void Function(VideoStat stat, {required bool on}) onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    context.l10n.ownVideoStats,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
              ),
              if (motion == null) ...[
                ItemBadge(itemId: videoMotionNewId, pro: !isPro),
                const SizedBox(width: AppSpacing.sm),
              ],
              AppPill(
                label: motion ?? context.l10n.videoMotion,
                icon: AppIcons.motion,
                variant: AppPillVariant.outlined,
                onPressed: onMotion,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            clipBehavior: Clip.none,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.75,
            children: [
              for (final stat in stats)
                Semantics(
                  button: true,
                  selected: on.contains(stat),
                  label: name(stat),
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () => onTap(stat, on: on.contains(stat)),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: on.contains(stat)
                                  ? AppColors.neutral100
                                  : theme.colorScheme.surfaceContainerHigh,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.thumb),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                name(stat),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: on.contains(stat)
                                      ? AppColors.neutral0
                                      : AppColors.neutral100,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (!isPro && !stat.isFree)
                          const Positioned(
                            top: -8,
                            right: -2,
                            child: ProBadge(),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The bright parts of the clip, over the stickers.
class _Clouds extends StatelessWidget {
  const _Clouds({required this.picture, required this.crop});

  final ValueNotifier<Widget?> picture;
  final Rect crop;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: picture,
        builder: (context, picture, _) => picture == null
            ? const SizedBox.shrink()
            : ColorFiltered(
                colorFilter: cloudsFilter,
                child: CropBox(crop: crop, child: picture),
              ),
      );
}
