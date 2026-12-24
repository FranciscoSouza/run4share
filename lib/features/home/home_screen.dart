import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/brand.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/platform.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/tab_scroll.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/activities/strava_sync.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/create_screen.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/health/connect_health.dart';
import 'package:run4share/features/health/health_connect_sync.dart';
import 'package:run4share/features/home/featured_templates.dart';
import 'package:run4share/features/home/strava_photo_strip.dart';
import 'package:run4share/features/news/whats_new_card.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/recap/recap_band.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/strava/strava_connection.dart';
import 'package:run4share/features/templates/template_cards.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/app_header.dart';
import 'package:run4share/shared/widgets/buttons.dart';
import 'package:run4share/shared/widgets/grouped_list.dart';
import 'package:run4share/shared/widgets/pills.dart';
import 'package:run4share/shared/widgets/side_rail.dart';
import 'package:run4share/shared/widgets/sport_filter.dart';

/// Activities tab: popular templates, then the activity list (synced from
/// Strava and added by hand), or the sources to connect when there is
/// nothing yet.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Start fetching older activities this far from the end of the list.
  static const _loadOlderWithin = 600.0;

  /// The sport filter's choice; null: All.
  SportKind? _sport;

  /// The workout shown beside the list on an open Duo; null: the first.
  int? _selected;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(ref.read(stravaSyncProvider.notifier).syncIfStale());
        unawaited(ref.read(healthConnectProvider.notifier).syncIfStale());
      }
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis == Axis.vertical &&
        notification.metrics.extentAfter < _loadOlderWithin) {
      unawaited(ref.read(stravaSyncProvider.notifier).loadOlder());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // Sync right after Strava is connected.
    ref.listen(stravaConnectionProvider, (previous, next) {
      if (previous?.value == null && next.value != null) {
        unawaited(ref.read(stravaSyncProvider.notifier).sync());
      }
    });

    final l10n = context.l10n;
    final connection = ref.watch(stravaConnectionProvider);
    final checking = connection.isLoading && !connection.hasValue;
    final stravaConnected = connection.value != null;
    final hub = ref.watch(healthConnectProvider);
    // Any source to sync from: Strava or Health Connect.
    final connected = stravaConnected || hub.connected;
    final activities = ref.watch(activitiesProvider).value;
    final stravaSync = ref.watch(stravaSyncProvider);
    // One status line for both sources.
    final sync = SyncState(
      syncing: stravaSync.syncing || hub.syncing,
      loadingOlder: stravaSync.loadingOlder,
      failed: stravaSync.failed || hub.failed,
      lastSyncedAt: [
        if (stravaSync.lastSyncedAt case final t?) t,
        if (hub.lastSyncedAt case final t?) t,
      ].fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a),
    );
    final hasActivities = activities?.isNotEmpty ?? false;
    // Sport filter: only sports in the list; a sport that's gone is All.
    final sports = sportsIn([
      for (final a in activities ?? const <Activity>[])
        sportKindOf(a.sportType),
    ]);
    final sport = sports.contains(_sport) ? _sport : null;
    final shown = [
      for (final a in activities ?? const <Activity>[])
        if (sport == null || filterSport(sportKindOf(a.sportType)) == sport) a,
    ];
    void connect() => context.push(AppRoutes.connectStrava);

    // Pinned: the header stays while the page scrolls under it
    // (Francisco, 18 Nov 2026). No Connect Strava button in it: the
    // sources list and Settings offer it (Francisco, 29 Nov 2026).
    final shape = context.windowShape;
    final wide = shape.isWide;
    // An open Duo has two halves, each with its own edges.
    final selected = !wide
        ? null
        : shown.where((a) => a.id == _selected).firstOrNull ??
            shown.firstOrNull;
    final tiles = [
      for (final activity in shown)
        _ActivityTile(
          activity: activity,
          selected: wide ? activity.id == selected?.id : null,
          onSelect: () => setState(() => _selected = activity.id),
        ),
    ];
    final list = ListView(
      controller: ref.watch(tabScrollProvider).of(activitiesTab),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        if (sync.syncing) _PullingBanner(text: l10n.homePulling),
        const WhatsNewCard(),
        if (!wide) ...[
          const _TemplatesHeading(),
          const SizedBox(height: AppSpacing.sm),
          if (shape.isTall) const _FeaturedRow() else const FeaturedTemplates(),
          const SizedBox(height: AppSpacing.xl),
        ],
        if (activities == null || checking)
          const SizedBox.shrink()
        else if (connected || hasActivities) ...[
          const RecapBand(),
          _ActivitiesHeader(sync: sync, connected: connected),
          const SizedBox(height: AppSpacing.sm),
          if (sports.length > 1) ...[
            SportFilter(
              sports: sports,
              selected: sport,
              onChanged: (value) {
                ref.track(AnalyticsEvent.sportFilter, {
                  'sport': value?.name ?? 'all',
                  'from': 'home',
                });
                setState(() => _sport = value);
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          // Apple Health hides a refusal as "no data": say where to look.
          if (hub.connected &&
              hub.empty &&
              ref.read(platformProvider) == TargetPlatform.iOS)
            _Message(text: l10n.hubEmptyApple),
          if (!hasActivities)
            _Message(
              text: sync.syncing
                  ? l10n.homeSyncing
                  : connected
                      ? l10n.homeNoActivities
                      : l10n.homeNoActivitiesYet,
            )
          else
            ...shape.isTall ? _inPairs(tiles) : tiles,
          if (activities.any((a) => a.source == ActivitySource.strava))
            const _PoweredByStrava(),
          if (stravaConnected && sync.loadingOlder)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (!stravaConnected || !hub.connected) ...[
            const SizedBox(height: AppSpacing.lg),
            ..._sources(context, connect: connect),
          ],
        ] else
          ..._sources(context, connect: connect, addManually: true),
      ],
    );
    final body = _page(list, stravaConnected: stravaConnected, hub: hub);
    if (!wide) return body;
    return TwoPanes(
      left: body,
      right: selected != null
          ? WorkoutChoices(activity: selected)
          // Nothing to make a post from yet: what posts look like.
          : activities == null || checking
              ? const SizedBox.shrink()
              : const _TemplatesPane(),
    );
  }

  /// [list] under the pinned header, with pull to refresh once there's a
  /// source.
  Widget _page(
    Widget list, {
    required bool stravaConnected,
    required HubState hub,
  }) {
    final connected = stravaConnected || hub.connected;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const AppHeader(),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: stravaConnected ? _onScroll : null,
              child: connected
                  ? RefreshIndicator.noSpinner(
                      onRefresh: () => Future.wait([
                        ref.read(stravaSyncProvider.notifier).sync(),
                        ref.read(healthConnectProvider.notifier).sync(),
                      ]),
                      child: list,
                    )
                  : list,
            ),
          ),
        ],
      ),
    );
  }

  /// Two cards a row, where a window is wide enough.
  static List<Widget> _inPairs(List<Widget> tiles) => [
        for (var i = 0; i < tiles.length; i += 2)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: tiles[i]),
              Expanded(
                child: i + 1 < tiles.length
                    ? tiles[i + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
      ];

  List<Widget> _sources(
    BuildContext context, {
    required VoidCallback connect,
    bool addManually = false,
  }) {
    final l10n = context.l10n;
    return [
      _Heading(
        l10n.homeBringWorkouts,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: AppSpacing.md),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: GroupedListCard(
          children: [
            if (ref.watch(stravaConnectionProvider).value == null)
              GroupedListTile(
                icon: AppIcons.link,
                title: Brand.strava,
                subtitle: l10n.sourceStravaSubtitle,
                trailing: AppPill(
                  label: l10n.actionConnect,
                  variant: AppPillVariant.dark,
                  onPressed: connect,
                ),
              ),
            // Only the phone's own health source (Apple Health on
            // iPhone, Health Connect on Android).
            if (healthSourceFor(ref.read(platformProvider)) case final source?)
              GroupedListTile(
                icon: source == HealthSource.appleHealth
                    ? AppIcons.heart
                    : AppIcons.pulse,
                title: source == HealthSource.appleHealth
                    ? Brand.appleHealth
                    : Brand.healthConnect,
                subtitle: source == HealthSource.appleHealth
                    ? l10n.sourceOnIphone
                    : l10n.sourceOnAndroid,
                trailing: ref.watch(healthConnectProvider).connected
                    ? Icon(
                        AppIcons.check,
                        color: Theme.of(context).colorScheme.primary,
                      )
                    : AppPill(
                        label: l10n.actionConnect,
                        variant: AppPillVariant.outlined,
                        onPressed: () => connectHealthConnect(context, ref),
                      ),
              ),
          ],
        ),
      ),
      if (addManually && context.windowShape.isWide) ...[
        const SizedBox(height: AppSpacing.md),
        const _NeverPosts(),
      ],
      if (addManually) ...[
        const SizedBox(height: AppSpacing.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: AppButton(
            label: l10n.homeAddManually,
            icon: AppIcons.plus,
            variant: AppButtonVariant.secondary,
            onPressed: () => context.push(AppRoutes.newActivity),
          ),
        ),
        if (context.windowShape.isWide) const _NoActivitiesYet(),
      ],
    ];
  }
}

/// A promise from the Strava screen, where there's room for it here too.
class _NeverPosts extends StatelessWidget {
  const _NeverPosts();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          Icon(AppIcons.shield, size: 22, color: theme.colorScheme.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${l10n.connectNeverPosts}. ',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  TextSpan(text: l10n.connectNeverPostsDetail),
                ],
              ),
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

/// Where the workouts will be, on an open Duo's first Home.
class _NoActivitiesYet extends StatelessWidget {
  const _NoActivitiesYet();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colour = theme.colorScheme.outlineVariant;
    Widget bar(double part, double height) => FractionallySizedBox(
          widthFactor: part,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: colour,
              borderRadius: BorderRadius.circular(height / 2),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.homeYourActivities,
              style: theme.textTheme.headlineSmall,
            ),
          ),
          Text(l10n.homeNoActivitiesYet, style: theme.textTheme.bodySmall),
          for (var i = 0; i < 2; i++)
            Container(
              margin: const EdgeInsets.only(top: AppSpacing.md),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: colour),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colour,
                      borderRadius: BorderRadius.circular(AppRadius.tile),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        bar(0.4, 12),
                        const SizedBox(height: AppSpacing.sm),
                        bar(0.65, 10),
                      ],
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

/// Strava's attribution, under lists that show Strava data.
class _PoweredByStrava extends StatelessWidget {
  const _PoweredByStrava();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Center(
        child: Image.asset(
          'assets/strava/powered_by_strava.png',
          width: 148,
          height: 15,
          semanticLabel: 'Powered by Strava',
        ),
      ),
    );
  }
}

class _PullingBanner extends StatelessWidget {
  const _PullingBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colour = Theme.of(context).colorScheme.onPrimaryContainer;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        AppSpacing.lg,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colour,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivitiesHeader extends ConsumerWidget {
  const _ActivitiesHeader({required this.sync, required this.connected});

  final SyncState sync;
  final bool connected;

  String? _status(BuildContext context, DateTime now) {
    final l10n = context.l10n;
    if (!connected) return null;
    if (sync.syncing) return l10n.homeSyncing;
    if (sync.failed) return l10n.homeSyncFailed;
    final last = sync.lastSyncedAt;
    if (last == null) return null;
    final ago = now.difference(last);
    if (ago.inMinutes < 1) return l10n.homeSyncedJustNow;
    if (ago.inHours < 1) return l10n.homeSyncedMinutes(ago.inMinutes);
    if (ago.inDays < 1) return l10n.homeSyncedHours(ago.inHours);
    final locale = Localizations.localeOf(context).toString();
    return l10n.homeSyncedOn(DateFormat('d MMM', locale).format(last));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = _status(context, ref.watch(clockProvider)());
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.page,
        right: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.homeYourActivities,
                    style: theme.textTheme.headlineSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (status != null)
                  Text(
                    status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: sync.failed
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          // In words: the tab bar's Create has the plus.
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.push(AppRoutes.newActivity),
                child: Text(l10n.homeAddByHand, textAlign: TextAlign.center),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _ActivityAction { edit, delete }

/// "Make posts like these", with See all.
class _TemplatesHeading extends StatelessWidget {
  const _TemplatesHeading();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: _Heading(
                context.l10n.homeTemplatesTitle,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            TextButton(
              onPressed: () => context.push(AppRoutes.templates),
              child: Text(context.l10n.homeSeeAll),
            ),
          ],
        ),
      );
}

/// An open Duo's right half while there are no workouts: the featured
/// templates, large.
class _TemplatesPane extends StatelessWidget {
  const _TemplatesPane();

  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: LayoutBuilder(
          // All but the heading, the dots and the name under it.
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Column(
              children: [
                const _TemplatesHeading(),
                const SizedBox(height: AppSpacing.md),
                FeaturedTemplates(
                  named: true,
                  cardWidth: ((box.maxHeight - 190) * 9 / 16).clamp(140, 256),
                ),
              ],
            ),
          ),
        ),
      );
}

/// The featured templates four across, where a carousel of small cards
/// would leave the sides empty (an open Duo, tall).
class _FeaturedRow extends ConsumerWidget {
  const _FeaturedRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isPro = ref.watch(isProProvider);
    return LayoutBuilder(
      builder: (context, box) {
        final width =
            (box.maxWidth - AppSpacing.page * 2 - AppSpacing.md * 3) / 4;
        return SizedBox(
          height: width * 16 / 9 + 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            itemCount: featuredCards.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
            itemBuilder: (context, i) {
              final card = featuredCards[i];
              return Tooltip(
                message: card.what(l10n, isPro: isPro),
                excludeFromSemantics: true,
                child: SizedBox(
                  width: width,
                  child: TemplateTile(
                    card: card,
                    isPro: isPro,
                    // One moving picture is enough.
                    playing: i == 0,
                    onTap: () {
                      ref.track(AnalyticsEvent.templateOpen, {
                        'template_id': card.id,
                        'from': 'home',
                      });
                      unawaited(context.push(card.route()));
                    },
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ActivityTile extends ConsumerWidget {
  const _ActivityTile({
    required this.activity,
    required this.selected,
    required this.onSelect,
  });

  final Activity activity;

  /// Whether what's beside the list is about it; null: there's nothing
  /// beside it, and a tap opens Create.
  final bool? selected;
  final VoidCallback onSelect;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteActivityTitle),
        content: Text(l10n.deleteActivityBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(activityRepositoryProvider).deleteManual(activity.id);
    ref.track(AnalyticsEvent.activityDelete);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.activityDeleted)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final format = ActivityFormat(
      l10n: l10n,
      locale: Localizations.localeOf(context).toString(),
      units: ref.watch(unitsProvider),
    );
    final manual = activity.source == ActivitySource.manual;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.md,
      ),
      child: format.card(
        activity,
        onTap: () {
          ref
            ..read(templateChoiceProvider.notifier).choose(null)
            ..track(AnalyticsEvent.activityOpen, {
              'source': activity.source.name,
              'sport': activity.sportType,
            });
          if (selected != null) return onSelect();
          unawaited(
            context.push(AppRoutes.create(activityId: activity.id)),
          );
        },
        // The route and the Strava photos on the activity, to use as the
        // background (the route: on any card that has one).
        // Beside an open Duo's list, Create has that row.
        footer: selected == null && hasPhotoRow(activity)
            ? StravaPhotoStrip(activity: activity)
            : null,
        selected: selected ?? false,
        compact: context.windowShape != WindowShape.phone,
        trailing: manual
            ? PopupMenuButton<_ActivityAction>(
                icon: const Icon(AppIcons.more),
                tooltip: l10n.activityMenu,
                onSelected: (action) => switch (action) {
                  _ActivityAction.edit => context.push(
                      AppRoutes.editActivity(activity.id),
                    ),
                  _ActivityAction.delete => _delete(context, ref),
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _ActivityAction.edit,
                    child: ListTile(
                      leading: const Icon(AppIcons.edit),
                      title: Text(l10n.actionEdit),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: _ActivityAction.delete,
                    child: ListTile(
                      leading: Icon(
                        AppIcons.trash,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      title: Text(
                        l10n.actionDelete,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              )
            : null,
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Semantics(header: true, child: Text(text, style: style)),
    );
  }
}
