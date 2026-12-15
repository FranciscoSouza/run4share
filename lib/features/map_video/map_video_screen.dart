import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/map_video/map_scene.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_video_view.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/privacy/route_privacy_sheet.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';
import 'package:run4share/shared/widgets/pills.dart';
import 'package:run4share/shared/widgets/pro_badge.dart';
import 'package:run4share/shared/widgets/side_rail.dart';
import 'package:run4share/shared/widgets/stage_page.dart';

/// A map video's layout, figures, length and privacy, all in one place.
/// Then Share.
class MapVideoScreen extends ConsumerStatefulWidget {
  const MapVideoScreen({super.key});

  @override
  ConsumerState<MapVideoScreen> createState() => _MapVideoScreenState();
}

class _MapVideoScreenState extends ConsumerState<MapVideoScreen> {
  bool _details = false;

  /// Counts up to play it from the start.
  int _again = 0;

  MapVideoNotifier get _video => ref.read(mapVideoProvider.notifier);

  Future<void> _share() async {
    final open = !ref.read(routePrivacyProvider).asked;
    if (!await askRoutePrivacy(context, ref) || !mounted) return;
    // Just hidden: seen before it's shared.
    if (open && ref.read(routePrivacyProvider).hide) return;
    final video = ref.read(mapVideoProvider);
    if (video == null) return;
    if (video.needsPro && !ref.read(isProProvider)) {
      final l10n = context.l10n;
      ref.track(AnalyticsEvent.proGate, {'feature': 'video:map'});
      final seePro = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.mapProTitle),
          content: Text(l10n.mapProBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.mapProFree),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.editorProStickersSeePro),
            ),
          ],
        ),
      );
      if (seePro == null || !mounted) return;
      if (seePro) {
        unawaited(context.push(AppRoutes.pro));
      } else {
        // Shown before it's shared: the video changes.
        _video.makeFree();
      }
      return;
    }
    ref.track(AnalyticsEvent.shareOpen, {'mode': 'map_video'});
    unawaited(context.push(AppRoutes.mapVideoShare));
  }

  static String _name(AppLocalizations l10n, MapStat stat, SportKind sport) =>
      switch (stat) {
        MapStat.distance => l10n.statDistance,
        MapStat.pace =>
          sport == SportKind.ride ? l10n.statSpeed : l10n.statPace,
        MapStat.time => l10n.statTime,
        MapStat.heartRate => l10n.chartHeartRate,
        MapStat.climb => l10n.statElevation,
        MapStat.splits => l10n.chartSplits,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final video = ref.watch(mapVideoProvider);
    final activity = video == null
        ? null
        : ref.watch(activityByIdProvider(video.activityId)).value;
    if (activity != null && !_details) {
      _details = true;
      unawaited(fetchMapDetails(ref, activity));
    }
    final scene = activity == null
        ? null
        : MapScene.of(
            activity,
            mapFormat(context, ref.watch(unitsProvider)),
            ref.watch(routePrivacyProvider),
          );
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) => BarOrRail(
          title: l10n.mapVideoTitle,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: AppPill(
                label: l10n.actionShare,
                onPressed: scene == null ? null : _share,
              ),
            ),
          ],
          body: video == null || activity == null
              ? const StageLoading()
              : context.windowShape.hasRail
                  ? _railPage(context, video, activity, scene)
                  : SafeArea(
                      top: false,
                      child: Column(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xl,
                                vertical: AppSpacing.sm,
                              ),
                              child: Center(
                                child: _picture(activity, video),
                              ),
                            ),
                          ),
                          _controls(context, video, activity, scene),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }

  Widget _picture(Activity activity, MapVideo video) => Semantics(
        image: true,
        label: activity.name,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: MapVideoView(
            key: ValueKey(_again),
            activity: activity,
            video: video,
          ),
        ),
      );

  Widget _railPage(
    BuildContext context,
    MapVideo video,
    Activity activity,
    MapScene? scene,
  ) =>
      StagePage(
        stage: _picture(activity, video),
        title: context.l10n.mapVideoTitle,
        subtitle: activity.name,
        controls: [
          if (context.windowShape.isWide) ...[
            Text(
              context.l10n.mapColours,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (final (i, colour) in mapColours.indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: _ColourChoice(
                      colour: colour,
                      label: context.l10n.routeBackgroundNumber(i + 1),
                      selected: colour.photoId == video.photoId,
                      onTap: () => ref.read(mapVideoProvider.notifier).video =
                          video.copyWith(photoId: colour.photoId),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          _controls(context, video, activity, scene),
        ],
        footer: AppButton(
          label: context.l10n.actionShare,
          icon: AppIcons.share,
          onPressed: scene == null ? null : _share,
        ),
        railBottom: [
          RailButton(
            icon: AppIcons.play,
            label: context.l10n.videoPlayAgain,
            onTap: () => setState(() => _again++),
          ),
        ],
      );

  Widget _controls(
    BuildContext context,
    MapVideo video,
    Activity activity,
    MapScene? scene,
  ) {
    final l10n = context.l10n;
    final isPro = ref.watch(isProProvider);
    return Padding(
      // A rail page has its own margins.
      padding: EdgeInsets.symmetric(
        horizontal: context.windowShape.hasRail ? 0 : AppSpacing.page,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<MapLayout>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: MapLayout.side, label: Text(l10n.mapSide)),
              ButtonSegment(
                value: MapLayout.big,
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(l10n.mapBig)),
                    if (!isPro) ...[
                      const SizedBox(width: AppSpacing.sm),
                      const ProBadge(),
                    ],
                  ],
                ),
              ),
            ],
            selected: {video.layout},
            onSelectionChanged: (s) => _video.setLayout(s.single),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final stat in MapStat.values)
                  if (scene == null || scene.offered.contains(stat))
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: FilterChip(
                        showCheckmark: false,
                        label: Text(
                          _name(l10n, stat, sportKindOf(activity.sportType)),
                        ),
                        selected: video.stats.contains(stat),
                        onSelected: (_) => _video.toggle(stat),
                      ),
                    ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(child: Text(l10n.mapLength)),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (final s in mapVideoLengths)
                    ButtonSegment(value: s, label: Text(l10n.mapSeconds(s))),
                ],
                selected: {video.seconds},
                onSelectionChanged: (s) => _video.setSeconds(s.single),
              ),
            ],
          ),
          // The same switch as in Settings: for everything shared.
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              l10n.routeAskHide,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            subtitle: Text(l10n.routeHideSubtitle),
            value: ref.watch(routePrivacyProvider).hide,
            onChanged: (hide) => unawaited(
              ref.read(routePrivacyProvider.notifier).setHidden(hide: hide),
            ),
          ),
        ],
      ),
    );
  }
}

/// One of the plain colours behind the route.
class _ColourChoice extends StatelessWidget {
  const _ColourChoice({
    required this.colour,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final MapColour colour;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 52,
            height: 52,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.thumb),
              border: Border.all(
                color: selected ? AppColors.primary60 : Colors.transparent,
                width: 3,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colour.swatch,
                borderRadius: BorderRadius.circular(AppRadius.thumb - 5),
              ),
            ),
          ),
        ),
      );
}
