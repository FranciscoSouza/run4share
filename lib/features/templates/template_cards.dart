import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/theme_messages.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/templates/template_canvas.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_template_view.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/new_badge.dart';
import 'package:run4share/shared/widgets/play_mark.dart';
import 'package:run4share/shared/widgets/sport_filter.dart';

/// A template of either kind, photo or video, as the lists show it.
sealed class FeaturedCard {
  const FeaturedCard();

  String get id;
  String get name;
  String get itemId;
  SportKind get sport;

  /// Its preview; with [activityId] that workout's figures are already in
  /// it, and using it doesn't ask for one.
  String route({int? activityId});
  String what(AppLocalizations l10n, {required bool isPro});
  bool locked({required bool isPro});

  /// Why an activity can't be used ("No elevation in this activity"), or
  /// null when it can.
  String? missing(AppLocalizations l10n, StickerData data);
}

class FeaturedPhoto extends FeaturedCard {
  const FeaturedPhoto(this.template);

  final StoryTemplate template;

  @override
  String get id => template.id;
  @override
  String get name => template.name;
  @override
  String get itemId => templateNewId(id);
  @override
  SportKind get sport => template.sport;
  @override
  String route({int? activityId}) =>
      AppRoutes.template(id, activityId: activityId);
  @override
  String what(AppLocalizations l10n, {required bool isPro}) =>
      templateWhat(l10n, template, isPro: isPro);
  @override
  bool locked({required bool isPro}) => templateLocked(template, isPro: isPro);
  @override
  String? missing(AppLocalizations l10n, StickerData data) =>
      switch (data.missingFor(template.theme)) {
        final metric? => themeMissingMessage(l10n, metric),
        null => null,
      };
}

class FeaturedVideo extends FeaturedCard {
  const FeaturedVideo(this.template);

  final VideoTemplate template;

  @override
  String get id => template.id;
  @override
  String get name => template.name;
  @override
  String get itemId => videoNewId(id);
  @override
  SportKind get sport => template.sport;
  @override
  String route({int? activityId}) =>
      AppRoutes.video(id, activityId: activityId);
  @override
  String what(AppLocalizations l10n, {required bool isPro}) =>
      videoWhat(l10n, template, isPro: isPro);
  @override
  bool locked({required bool isPro}) => template.pro && !isPro;
  @override
  String? missing(AppLocalizations l10n, StickerData data) {
    for (final metric in template.needs) {
      if (data.has(metric)) continue;
      return metric == Metric.elevation
          ? l10n.videoNeedsClimb
          : themeMissingMessage(l10n, metric);
    }
    return null;
  }
}

/// The templates [activity] can fill, for "Start from a template": its own
/// sport first, free ones before Pro ones without Pro, and two moving ones
/// for each still one.
List<FeaturedCard> cardsFor(
  Activity activity,
  ActivityFormat format, {
  required bool isPro,
}) {
  final data = stickerDataFor(activity, format);
  final sport = filterSport(sportKindOf(activity.sportType));
  List<T> order<T extends FeaturedCard>(Iterable<T> cards) {
    final fits = [
      for (final c in cards)
        if (c.missing(format.l10n, data) == null) c,
    ];
    int rank(FeaturedCard c) =>
        (filterSport(c.sport) == sport ? 0 : 2) +
        (c.locked(isPro: isPro) ? 1 : 0);
    return [
      for (var r = 0; r < 4; r++)
        for (final c in fits)
          if (rank(c) == r) c,
    ];
  }

  final videos = order(videoTemplates.map(FeaturedVideo.new));
  final photos = order(storyTemplates.map(FeaturedPhoto.new));
  return [
    for (var i = 0; i * 2 < videos.length || i < photos.length; i++) ...[
      ...videos.skip(i * 2).take(2),
      ...photos.skip(i).take(1),
    ],
  ];
}

/// Two columns of 9:16 tiles with room for the name under each.
const templateGrid = SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: 2,
  crossAxisSpacing: AppSpacing.md,
  mainAxisSpacing: AppSpacing.lg,
  childAspectRatio: 9 / 16 * 0.86,
);

/// The same in [columns], for an open Duo; the name's height is the same
/// under a smaller picture.
class TemplateColumns extends SliverGridDelegate {
  const TemplateColumns(this.columns);

  final int columns;

  static const _name = 34.0;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final width =
        (constraints.crossAxisExtent - AppSpacing.md * (columns - 1)) / columns;
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      crossAxisSpacing: AppSpacing.md,
      mainAxisSpacing: AppSpacing.md,
      mainAxisExtent: width * 16 / 9 + _name,
    ).getLayout(constraints);
  }

  @override
  bool shouldRelayout(TemplateColumns old) => old.columns != columns;
}

/// The grid for this window: two columns on a phone, more where there's
/// room.
SliverGridDelegate templateGridFor(WindowShape shape) => switch (shape) {
      WindowShape.phone => templateGrid,
      WindowShape.closed => const TemplateColumns(2),
      WindowShape.wide => const TemplateColumns(3),
      WindowShape.tall => const TemplateColumns(4),
    };

/// [card] as a 9:16 picture or scene with its badges: the sample figures,
/// or [activity]'s own. The name goes under it unless [showName] is off.
class TemplateTile extends ConsumerWidget {
  const TemplateTile({
    required this.card,
    required this.onTap,
    required this.isPro,
    this.activity,
    this.playing = true,
    this.showName = true,
    this.selected = false,
    super.key,
  });

  final FeaturedCard card;
  final VoidCallback onTap;
  final bool isPro;
  final Activity? activity;

  /// Whether a video moves; a still one carries a play mark.
  final bool playing;
  final bool showName;

  /// Outlined: it's the one shown beside the list (an open Duo).
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final activity = this.activity;
    final pixels = (200 * MediaQuery.devicePixelRatioOf(context)).round();
    return Semantics(
      button: true,
      selected: selected ? true : null,
      label: '${card.name}, ${card.what(l10n, isPro: isPro)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.thumb),
                ),
                foregroundDecoration: selected
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.thumb),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.primary,
                          width: 3,
                        ),
                      )
                    : null,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: 180,
                        height: 320,
                        child: switch (card) {
                          FeaturedPhoto(:final template) => TemplateCanvas(
                              template: template,
                              watermark: false,
                              activity: activity,
                              decodeWidth: pixels,
                            ),
                          FeaturedVideo(:final template) => VideoTemplateView(
                              template: template,
                              watermark: false,
                              playing: playing,
                              stats: activity == null
                                  ? null
                                  : SceneStats.of(
                                      activity,
                                      activityFormat(context, ref),
                                    ),
                            ),
                        },
                      ),
                    ),
                    if (card is FeaturedVideo && !playing)
                      const Positioned(top: 8, left: 8, child: PlayMark()),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: ItemBadge(
                        itemId: card.itemId,
                        pro: card.locked(isPro: isPro),
                        // Small tiles have room for one.
                        both: showName,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (showName) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                card.name,
                style: Theme.of(context).textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Moving or still templates, one or the other.
class MovingOrStill extends StatelessWidget {
  const MovingOrStill({
    required this.moving,
    required this.onChanged,
    super.key,
  });

  final bool moving;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: true,
              icon: const Icon(AppIcons.video, size: 18),
              label: Text(context.l10n.templatesMoving),
            ),
            ButtonSegment(
              value: false,
              icon: const Icon(AppIcons.image, size: 18),
              label: Text(context.l10n.templatesStill),
            ),
          ],
          selected: {moving},
          onSelectionChanged: (s) => onChanged(s.single),
        ),
      );
}
