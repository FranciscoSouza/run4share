import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_video_view.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/stickers/sticker_facts.dart';
import 'package:run4share/features/templates/template_cards.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';
import 'package:run4share/shared/widgets/icon_tile.dart';
import 'package:run4share/shared/widgets/new_badge.dart';
import 'package:run4share/shared/widgets/sport_filter.dart';

/// Where every post starts (Francisco, 11 Dec 2026): the workout on top,
/// then what to make of it: a map video, the user's own photo or video, or
/// a template, all showing that workout. Opened by tapping a workout, by
/// its reminder, or by the Create button with the newest workout.
class CreateScreen extends ConsumerStatefulWidget {
  const CreateScreen({this.activityId, super.key});

  final int? activityId;

  @override
  ConsumerState<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends ConsumerState<CreateScreen> {
  /// Enough to choose from; the rest are in See all.
  static const _cards = 10;

  late int? _chosen = widget.activityId;

  void _open(String kind, String route) {
    ref
      ..read(templateChoiceProvider.notifier).choose(null)
      ..track(AnalyticsEvent.createChoice, {'kind': kind});
    unawaited(context.push(route));
  }

  Future<void> _change(int current) async {
    final id = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _WorkoutSheet(current: current),
    );
    if (id != null && mounted) setState(() => _chosen = id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final activities = ref.watch(activitiesProvider).value;
    // Newest first; also when the chosen one is gone.
    final activity = activities?.where((a) => a.id == _chosen).firstOrNull ??
        activities?.firstOrNull;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.close, size: 26),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.createTitle),
      ),
      body: activities == null
          ? const SizedBox.shrink()
          : activity == null
              ? const _NoWorkouts()
              : _choices(context, activity),
    );
  }

  Widget _choices(BuildContext context, Activity activity) {
    final l10n = context.l10n;
    final isPro = ref.watch(isProProvider);
    // With the hidden ends taken off, is there a route left to draw?
    final route =
        ref.watch(stickerFactsProvider(activity.id))?.hasRoute ?? false;
    final cards = cardsFor(
      activity,
      activityFormat(context, ref),
      isPro: isPro,
    ).take(_cards).toList();

    Widget tile(FeaturedCard card, {required bool showName}) => TemplateTile(
          key: ValueKey(card.itemId),
          card: card,
          activity: activity,
          isPro: isPro,
          // Only the map moves: a screen full of moving pictures is noise.
          playing: false,
          showName: showName,
          onTap: () {
            ref
              ..track(AnalyticsEvent.createChoice, {'kind': 'template'})
              ..track(AnalyticsEvent.templateOpen, {
                'template_id': card.id,
                'from': 'create',
              });
            unawaited(context.push(card.route(activityId: activity.id)));
          },
        );
    void ownPhoto() => _open('own', AppRoutes.choosePhoto(activity.id));

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          sliver: SliverList.list(
            children: [
              _WorkoutBar(
                activity: activity,
                onChange: () => unawaited(_change(activity.id)),
              ),
              const SizedBox(height: AppSpacing.lg),
              _Heading(l10n.createOwn),
              const SizedBox(height: AppSpacing.sm),
              if (route)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _MakeTile(
                        title: l10n.mapVideoTitle,
                        hint: l10n.createMapHint,
                        badge: const ItemBadge(itemId: mapVideoNewId),
                        onTap: () => _open(
                          'map',
                          AppRoutes.routeBackground(activity.id),
                        ),
                        child: MapVideoView(
                          activity: activity,
                          video: MapVideo(
                            activityId: activity.id,
                            photoId: mapColours.first.photoId,
                            seconds: 6,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _MakeTile(
                        title: l10n.createPhotoOrVideo,
                        hint: l10n.createPhotoHint,
                        icons: const [AppIcons.image, AppIcons.video],
                        onTap: ownPhoto,
                        child: _PhotoExample(activity: activity),
                      ),
                    ),
                  ],
                )
              else
                _PhotoCard(activity: activity, onTap: ownPhoto),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(child: _Heading(l10n.createTemplates)),
                  TextButton(
                    onPressed: () => _open(
                      'see_all',
                      AppRoutes.templatesFor(activity.id),
                    ),
                    child: Text(l10n.homeSeeAll),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (route)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 185,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.page),
                itemCount: cards.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: AppSpacing.md),
                itemBuilder: (context, i) => SizedBox(
                  width: 104,
                  child: tile(cards[i], showName: false),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            sliver: SliverGrid.builder(
              gridDelegate: templateGrid,
              itemCount: cards.length,
              itemBuilder: (context, i) => tile(cards[i], showName: true),
            ),
          ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
      );
}

/// The workout the post is about; tapping it chooses another.
class _WorkoutBar extends ConsumerWidget {
  const _WorkoutBar({required this.activity, required this.onChange});

  final Activity activity;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colours = theme.colorScheme;
    return Semantics(
      button: true,
      child: Material(
        color: colours.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: colours.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onChange,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                IconTile(
                  icon: sportIcon(sportKindOf(activity.sportType)),
                  size: 40,
                  background: AppColors.primary95,
                  foreground: AppColors.primary40,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.name,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        activityFormat(context, ref).summary(activity),
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  l10n.createChange,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colours.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(AppIcons.down, size: 18, color: colours.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A tall picture of what comes out, with its name and one line under it.
class _MakeTile extends StatelessWidget {
  const _MakeTile({
    required this.title,
    required this.hint,
    required this.onTap,
    required this.child,
    this.icons = const [],
    this.badge,
  });

  final String title;
  final String hint;
  final VoidCallback onTap;
  final Widget child;
  final List<IconData> icons;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '$title. $hint',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: Stack(
                children: [
                  child,
                  if (icons.isNotEmpty)
                    Positioned(
                      left: AppSpacing.sm,
                      bottom: AppSpacing.sm,
                      child: _Icons(icons: icons, onPicture: true),
                    ),
                  if (badge case final badge?)
                    Positioned(top: 8, right: 8, child: badge),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(title, style: theme.textTheme.titleMedium),
            Text(hint, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Says that both photos and videos will do.
class _Icons extends StatelessWidget {
  const _Icons({required this.icons, this.onPicture = false});

  final List<IconData> icons;
  final bool onPicture;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final icon in icons)
            Container(
              width: 34,
              height: 34,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: onPicture ? Colors.white : AppColors.primary95,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: AppColors.primary40),
            ),
        ],
      );
}

/// Stands for the user's own photo: a picture of the sport with the
/// workout's biggest figure on it.
class _PhotoExample extends ConsumerWidget {
  const _PhotoExample({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = stickerDataFor(activity, activityFormat(context, ref));
    final distance = themeById('big-distance')!;
    final theme = data.supports(distance) ? distance : themeById('big-time')!;
    final picture = switch (filterSport(sportKindOf(activity.sportType))) {
      SportKind.ride => 'cafe-stop',
      SportKind.hike => 'spring-lake',
      SportKind.workout => 'gym-hour',
      _ => 'coast-walk',
    };
    return StoryCanvas(
      format: ShareFormat.story,
      background: Image.asset(
        templatePicturePath(picture),
        fit: BoxFit.cover,
        cacheWidth: (200 * MediaQuery.devicePixelRatioOf(context)).round(),
      ),
      theme: theme,
      data: data,
      placement: StickerPlacement(center: theme.position),
      watermark: false,
    );
  }
}

/// The user's own photo or video when there's no route for a map: one wide
/// card, so the templates get the room.
class _PhotoCard extends StatelessWidget {
  const _PhotoCard({required this.activity, required this.onTap});

  final Activity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '${l10n.createPhotoOrVideo}. ${l10n.createPhotoHint}',
      excludeSemantics: true,
      child: Material(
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
                SizedBox(
                  width: 72,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                    child: _PhotoExample(activity: activity),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.createPhotoOrVideo,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        l10n.createPhotoHint,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const _Icons(icons: [AppIcons.image, AppIcons.video]),
                    ],
                  ),
                ),
                const Icon(AppIcons.right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Nothing to post about yet.
class _NoWorkouts extends StatelessWidget {
  const _NoWorkouts();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Text(
              l10n.createNoWorkouts,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: l10n.homeAddManually,
              icon: AppIcons.plus,
              onPressed: () => context.push(AppRoutes.newActivity),
            ),
          ],
        ),
      ),
    );
  }
}

/// Every workout; pops with the chosen one's ID.
class _WorkoutSheet extends ConsumerWidget {
  const _WorkoutSheet({required this.current});

  final int current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final activities =
        ref.watch(activitiesProvider).value ?? const <Activity>[];
    final format = activityFormat(context, ref);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 1,
      builder: (context, controller) => ListView.builder(
        controller: controller,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: activities.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _Heading(l10n.templateChooseActivity),
            );
          }
          final activity = activities[i - 1];
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: format.card(
              activity,
              onTap: () => Navigator.of(context).pop(activity.id),
              trailing: activity.id == current
                  ? Icon(
                      AppIcons.check,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}
