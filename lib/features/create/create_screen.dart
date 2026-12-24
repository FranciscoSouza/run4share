import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/story_canvas.dart';
import 'package:run4share/features/home/strava_photo_strip.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_video_view.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/recap/recap_card.dart';
import 'package:run4share/features/stickers/sticker_facts.dart';
import 'package:run4share/features/templates/template_cards.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/activity_card.dart';
import 'package:run4share/shared/widgets/buttons.dart';
import 'package:run4share/shared/widgets/icon_tile.dart';
import 'package:run4share/shared/widgets/new_badge.dart';
import 'package:run4share/shared/widgets/side_rail.dart';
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
  late int? _chosen = widget.activityId;

  /// Which templates show on an open Duo.
  bool _moving = true;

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
    final shape = context.windowShape;
    if (shape.hasRail) {
      return RailScaffold(
        top: const [RailBack(close: true)],
        bottom: const [RailTabs(creating: true)],
        body: activities == null
            ? const SizedBox.shrink()
            : activity == null
                ? const SafeArea(child: _NoWorkouts())
                : shape.isWide
                    ? _wide(context, activity)
                    : _choices(context, activity),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.close, size: 26),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => context.pop(),
        ),
        toolbarHeight: activity == null ? null : 64,
        title: activity == null
            ? Text(l10n.createTitle)
            : _WorkoutLine(
                activity: activity,
                title: l10n.createTitle,
                onChange: () => unawaited(_change(activity.id)),
              ),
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
    final shape = context.windowShape;
    final isPro = ref.watch(isProProvider);
    final route = _hasRoute(ref, activity);
    final cards = _cardsOf(context, ref, activity);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            shape.hasRail
                ? MediaQuery.paddingOf(context).top + AppSpacing.lg
                : 0,
            AppSpacing.page,
            0,
          ),
          sliver: SliverList.list(
            children: [
              if (shape.hasRail) ...[
                _Title(l10n.createTitle),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _WorkoutLine(
                    activity: activity,
                    onChange: () => unawaited(_change(activity.id)),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              MakeYourOwn(
                activity: activity,
                pictureHeight: switch (shape) {
                  WindowShape.phone => null,
                  WindowShape.tall => 260,
                  _ => 210,
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              const RecapCard(),
              TemplatesHeading(activity: activity),
            ],
          ),
        ),
        if (route && shape != WindowShape.tall)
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
                  child: _tileOf(
                    context,
                    ref,
                    cards[i],
                    activity,
                    isPro: isPro,
                    showName: false,
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            sliver: SliverGrid.builder(
              gridDelegate: templateGridFor(shape),
              itemCount: cards.length,
              itemBuilder: (context, i) => _tileOf(
                context,
                ref,
                cards[i],
                activity,
                isPro: isPro,
              ),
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

  /// An open Duo: the workout and what's the user's own on the left, every
  /// template it can fill on the right.
  Widget _wide(BuildContext context, Activity activity) {
    final l10n = context.l10n;
    final inset = MediaQuery.paddingOf(context);
    final isPro = ref.watch(isProProvider);
    final cards = [
      for (final c in _cardsOf(context, ref, activity, all: true))
        if ((c is FeaturedVideo) == _moving) c,
    ];
    return TwoPanes(
      left: ListView(
        padding: EdgeInsets.fromLTRB(
          inset.left + AppSpacing.xl,
          inset.top + AppSpacing.lg,
          AppSpacing.lg,
          inset.bottom + AppSpacing.xl,
        ),
        children: [
          _Title(l10n.createTitle),
          const SizedBox(height: AppSpacing.sm),
          _WorkoutBar(
            activity: activity,
            onChange: () => unawaited(_change(activity.id)),
          ),
          const SizedBox(height: AppSpacing.lg),
          MakeYourOwn(activity: activity, pictureHeight: 184),
          const SizedBox(height: AppSpacing.lg),
          const RecapCard(),
          if (hasPhotoRow(activity)) ...[
            _Heading(l10n.createFromWorkout),
            const SizedBox(height: AppSpacing.sm),
            StravaPhotoStrip(activity: activity, size: 104),
          ],
        ],
      ),
      right: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              inset.top + AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: TemplatesHeading(activity: activity),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: MovingOrStill(
              moving: _moving,
              onChanged: (moving) => setState(() => _moving = moving),
            ),
          ),
          Expanded(
            child: CustomScrollView(
              key: ValueKey((_moving, activity.id)),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    inset.bottom + AppSpacing.lg,
                  ),
                  sliver: SliverGrid.builder(
                    gridDelegate: const TemplateColumns(3),
                    itemCount: cards.length,
                    itemBuilder: (context, i) => _tileOf(
                      context,
                      ref,
                      cards[i],
                      activity,
                      isPro: isPro,
                    ),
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

/// With the hidden ends taken off, is there a route left to draw?
bool _hasRoute(WidgetRef ref, Activity activity) =>
    ref.watch(stickerFactsProvider(activity.id))?.hasRoute ?? false;

/// The templates offered for [activity]: enough to choose from, the rest
/// are in See all; or [all] of them.
List<FeaturedCard> _cardsOf(
  BuildContext context,
  WidgetRef ref,
  Activity activity, {
  bool all = false,
}) {
  final cards = cardsFor(
    activity,
    activityFormat(context, ref),
    isPro: ref.watch(isProProvider),
  );
  return all ? cards : cards.take(10).toList();
}

Widget _tileOf(
  BuildContext context,
  WidgetRef ref,
  FeaturedCard card,
  Activity activity, {
  required bool isPro,
  bool showName = true,
}) =>
    TemplateTile(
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

void _openChoice(
  BuildContext context,
  WidgetRef ref,
  String kind,
  String route,
) {
  ref
    ..read(templateChoiceProvider.notifier).choose(null)
    ..track(AnalyticsEvent.createChoice, {'kind': kind});
  unawaited(context.push(route));
}

/// "Make your own": a map video, when there's a route, and the user's own
/// photo or video.
class MakeYourOwn extends ConsumerWidget {
  const MakeYourOwn({required this.activity, this.pictureHeight, super.key});

  final Activity activity;

  /// Null: whole 9:16 pictures. An open or closed Duo has no room for them.
  final double? pictureHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    void ownPhoto() => _openChoice(
          context,
          ref,
          'own',
          AppRoutes.choosePhoto(activity.id),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(l10n.createOwn),
        const SizedBox(height: AppSpacing.sm),
        if (_hasRoute(ref, activity))
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MakeTile(
                  title: l10n.mapVideoTitle,
                  hint: l10n.createMapHint,
                  badge: const ItemBadge(itemId: mapVideoNewId),
                  pictureHeight: pictureHeight,
                  // The map's own colours carry on beside it.
                  beside: [mapColours.first.top, mapColours.first.bottom],
                  onTap: () => _openChoice(
                    context,
                    ref,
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
                  pictureHeight: pictureHeight,
                  onTap: ownPhoto,
                  child: _PhotoExample(activity: activity),
                ),
              ),
            ],
          )
        else
          _PhotoCard(activity: activity, onTap: ownPhoto),
      ],
    );
  }
}

/// "Start from a template", with See all.
class TemplatesHeading extends ConsumerWidget {
  const TemplatesHeading({required this.activity, super.key});

  final Activity activity;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
        children: [
          Expanded(child: _Heading(context.l10n.createTemplates)),
          TextButton(
            onPressed: () => _openChoice(
              context,
              ref,
              'see_all',
              AppRoutes.templatesFor(activity.id),
            ),
            child: Text(context.l10n.homeSeeAll),
          ),
        ],
      );
}

/// What to make of [activity], beside the list on an open Duo's Home: the
/// same choices as Create.
class WorkoutChoices extends ConsumerWidget {
  const WorkoutChoices({required this.activity, super.key});

  final Activity activity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final inset = MediaQuery.paddingOf(context);
    final isPro = ref.watch(isProProvider);
    final cards = _cardsOf(context, ref, activity).take(9).toList();
    return CustomScrollView(
      key: ValueKey(activity.id),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            inset.top + AppSpacing.lg,
            AppSpacing.lg,
            0,
          ),
          sliver: SliverList.list(
            children: [
              _Title(activity.name),
              Text(
                activityFormat(context, ref).summary(activity),
                style: text.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              MakeYourOwn(activity: activity, pictureHeight: 184),
              const SizedBox(height: AppSpacing.sm),
              TemplatesHeading(activity: activity),
            ],
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            inset.bottom + AppSpacing.lg,
          ),
          sliver: SliverGrid.builder(
            gridDelegate: const TemplateColumns(3),
            itemCount: cards.length,
            itemBuilder: (context, i) =>
                _tileOf(context, ref, cards[i], activity, isPro: isPro),
          ),
        ),
      ],
    );
  }
}

/// A screen's name where there's no bar to hold it.
class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(
          text,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontSize: 32,
              ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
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

/// The workout the post is about, in one small line so the choices get the
/// room (Francisco, 24 Dec 2026); tapping it chooses another.
class _WorkoutLine extends ConsumerWidget {
  const _WorkoutLine({
    required this.activity,
    required this.onChange,
    this.title,
  });

  final Activity activity;
  final VoidCallback onChange;

  /// The page's name above it, on the app bar.
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colour = theme.colorScheme.primary;
    final style = theme.textTheme.bodySmall?.copyWith(
      color: colour,
      fontWeight: FontWeight.w600,
    );
    final day =
        activityFormat(context, ref).date('EEE d MMM', activity.startLocal);
    return Semantics(
      button: true,
      label: '${context.l10n.createChange}: ${activity.name}, $day',
      excludeSemantics: true,
      child: InkWell(
        onTap: onChange,
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: title == null ? 0 : AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (title case final title?) Text(title),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        activity.name,
                        style: style,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(' · $day', style: style, maxLines: 1),
                    Icon(AppIcons.down, size: 16, color: colour),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The same with its figures, where an open Duo has room.
class _WorkoutBar extends ConsumerWidget {
  const _WorkoutBar({
    required this.activity,
    required this.onChange,
  });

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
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
                const SizedBox(height: AppSpacing.sm),
                ActivityFigures(
                  stats: activityFormat(context, ref).allStats(activity),
                ),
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
    this.pictureHeight,
    this.beside = const [],
  });

  /// Null: the whole 9:16 picture at the tile's width. Else this high: the
  /// picture whole in the middle of [beside], or filling it without any.
  final double? pictureHeight;
  final List<Color> beside;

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
                  if (pictureHeight case final height?)
                    Container(
                      height: height,
                      width: double.infinity,
                      decoration: beside.isEmpty
                          ? null
                          : BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: beside,
                              ),
                            ),
                      child: FittedBox(
                        fit: beside.isEmpty ? BoxFit.cover : BoxFit.contain,
                        alignment: beside.isEmpty
                            ? const Alignment(0, -0.35)
                            : Alignment.center,
                        clipBehavior: Clip.hardEdge,
                        child: SizedBox(width: 180, height: 320, child: child),
                      ),
                    )
                  else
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
      SportKind.pilates => 'reformer-light',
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
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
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
