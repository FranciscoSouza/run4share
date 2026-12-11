import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/templates/template_canvas.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/features/video/video_template_view.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/icon_tile.dart';
import 'package:run4share/shared/widgets/new_badge.dart';
import 'package:run4share/shared/widgets/sport_filter.dart';

/// Every template in two columns ("See all" on Home), with a sport filter
/// on top (Francisco, Dec 2026). Videos and Photos are two sections, videos
/// first (Francisco, 8 Dec 2026).
class TemplatesScreen extends ConsumerStatefulWidget {
  const TemplatesScreen({super.key});

  @override
  ConsumerState<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends ConsumerState<TemplatesScreen> {
  /// Null: All.
  SportKind? _sport;
  bool _videos = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sports = sportsIn([
      for (final t in storyTemplates) t.sport,
      for (final t in videoTemplates) t.sport,
    ]);
    bool shown(SportKind sport) =>
        _sport == null || filterSport(sport) == _sport;
    final isPro = ref.watch(isProProvider);
    void open(String id, String route) {
      ref.track(AnalyticsEvent.templateOpen, {
        'template_id': id,
        'from': 'see_all',
      });
      unawaited(context.push(route));
    }

    final tiles = _videos
        ? [
            for (final t in videoTemplates)
              if (shown(t.sport))
                _Tile(
                  key: ValueKey(videoNewId(t.id)),
                  name: t.name,
                  what: videoWhat(l10n, t, isPro: isPro),
                  itemId: videoNewId(t.id),
                  locked: t.pro && !isPro,
                  onTap: () => open(t.id, AppRoutes.video(t.id)),
                  child: VideoTemplateView(template: t, watermark: false),
                ),
          ]
        : [
            for (final t in storyTemplates)
              if (shown(t.sport))
                _Tile(
                  key: ValueKey(templateNewId(t.id)),
                  name: t.name,
                  what: templateWhat(l10n, t, isPro: isPro),
                  itemId: templateNewId(t.id),
                  locked: templateLocked(t, isPro: isPro),
                  onTap: () => open(t.id, AppRoutes.template(t.id)),
                  child: TemplateCanvas(template: t, watermark: false),
                ),
          ];
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.back, size: 30),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.templatesTitle),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.sm,
            ),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: true,
                    icon: const Icon(AppIcons.video, size: 18),
                    label: Text(l10n.templatesVideos),
                  ),
                  ButtonSegment(
                    value: false,
                    icon: const Icon(AppIcons.image, size: 18),
                    label: Text(l10n.templatesPhotos),
                  ),
                ],
                selected: {_videos},
                onSelectionChanged: (s) => setState(() => _videos = s.single),
              ),
            ),
          ),
          SportFilter(
            sports: sports,
            selected: _sport,
            onChanged: (value) {
              ref.track(AnalyticsEvent.sportFilter, {
                'sport': value?.name ?? 'all',
                'from': 'see_all',
              });
              setState(() => _sport = value);
            },
          ),
          Expanded(
            child: CustomScrollView(
              // Each section starts at its top.
              key: ValueKey(_videos),
              slivers: [
                if (_videos)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      AppSpacing.sm,
                      AppSpacing.page,
                      AppSpacing.sm,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        children: [
                          _MakeCard(
                            icon: AppIcons.route,
                            title: l10n.mapVideoUse,
                            hint: l10n.mapVideoUseHint,
                            itemId: mapVideoNewId,
                            onTap: () =>
                                open('map-video', AppRoutes.mapVideoActivity),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _MakeCard(
                            icon: AppIcons.video,
                            title: l10n.ownVideoUse,
                            hint: l10n.ownVideoUseHint,
                            itemId: ownVideoNewId,
                            onTap: () => open('own-video', AppRoutes.ownVideo),
                          ),
                        ],
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.xl,
                  ),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: AppSpacing.md,
                      mainAxisSpacing: AppSpacing.lg,
                      // A 9:16 tile plus room for the name under it.
                      childAspectRatio: 9 / 16 * 0.86,
                    ),
                    itemCount: tiles.length,
                    itemBuilder: (context, index) => tiles[index],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A map video or the user's own, above the video templates.
class _MakeCard extends StatelessWidget {
  const _MakeCard({
    required this.icon,
    required this.title,
    required this.hint,
    required this.itemId,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String hint;

  /// For the NEW tag.
  final String itemId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              IconTile(
                icon: icon,
                background: AppColors.primary95,
                foreground: AppColors.primary40,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    Text(
                      hint,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ItemBadge(itemId: itemId),
              const Icon(AppIcons.right),
            ],
          ),
        ),
      ),
    );
  }
}

/// A 9:16 picture or playing scene with its badges, the name under it.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.name,
    required this.what,
    required this.itemId,
    required this.locked,
    required this.onTap,
    required this.child,
    super.key,
  });

  final String name;
  final String what;

  /// For the NEW tag.
  final String itemId;
  final bool locked;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$name, $what',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.thumb),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(width: 180, height: 320, child: child),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: ItemBadge(
                        itemId: itemId,
                        pro: locked,
                        both: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              name,
              style: Theme.of(context).textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
