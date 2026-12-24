import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/activities/strava_sync.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/route_background_screen.dart'
    show BackgroundChoice;
import 'package:run4share/features/health/health_connect_sync.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/privacy/route_privacy_sheet.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/recap/recap.dart';
import 'package:run4share/features/recap/recap_data.dart';
import 'package:run4share/features/recap/recap_view.dart';
import 'package:run4share/features/remote/remote_flags.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';
import 'package:run4share/shared/widgets/pills.dart';
import 'package:run4share/shared/widgets/pro_badge.dart';
import 'package:run4share/shared/widgets/sport_filter.dart';
import 'package:run4share/shared/widgets/stage_page.dart';

/// What the buttons under the picture change, one at a time.
enum _Tool { period, sport, style, background }

/// Whether the recap's days are all on the phone.
enum _Load { loading, ready, failed }

/// A recap's days, sport, style and background, all in one place. Then
/// Share. Nothing is shown until every workout of those days is on the
/// phone: a total that's too low would be a lie on someone's story.
class RecapScreen extends ConsumerStatefulWidget {
  const RecapScreen({super.key});

  @override
  ConsumerState<RecapScreen> createState() => _RecapScreenState();
}

class _RecapScreenState extends ConsumerState<RecapScreen> {
  _Load _load = _Load.loading;

  /// The first day being loaded, or loaded.
  DateTime? _from;

  /// Health Connect holds back what's older than 30 days.
  bool _misses = false;
  bool _picking = false;
  _Tool _tool = _Tool.style;
  double _zoomAtStart = 1;

  RecapNotifier get _recap => ref.read(recapProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final month = ref.readRecapMonth().period;
      final recap = _recap.recap ??= Recap(
        until: ref.read(clockProvider)(),
        period: month,
        photoId: mapColours.first.photoId,
      );
      // An old one opened again without Pro.
      if (!recap.period.free && !ref.read(isProProvider)) {
        _recap.recap = recap.copyWith(period: month);
      }
      unawaited(_loadDays());
    });
  }

  Future<void> _loadDays() async {
    final recap = ref.read(recapProvider);
    // Turned off to spare Strava: ask it nothing.
    if (recap == null || !ref.read(recapEnabledProvider)) return;
    final from = recap.span.from;
    setState(() {
      _from = from;
      _load = _Load.loading;
      _misses = false;
    });
    // The day before too: these are the user's days, Strava counts in UTC.
    final all = await ref
        .read(stravaSyncProvider.notifier)
        .loadBackTo(from.subtract(const Duration(days: 1)));
    final misses =
        await ref.read(healthConnectProvider.notifier).missesSince(from);
    if (!mounted || _from != from) return;
    setState(() {
      _load = all ? _Load.ready : _Load.failed;
      _misses = misses;
    });
  }

  Future<void> _allowOlder() async {
    final ok = await ref.read(healthConnectProvider.notifier).loadHistory();
    if (ok && mounted) setState(() => _misses = false);
  }

  void _change(Recap recap) {
    final from = _recap.recap?.span.from;
    _recap.recap = recap;
    if (recap.span.from != from) unawaited(_loadDays());
  }

  /// A longer period is neither fetched nor shown without Pro: it costs
  /// requests to Strava, and a screenshot would do (Francisco, 24 Dec 2026).
  /// Bought there, it's chosen on the way back.
  Future<void> _choosePeriod(RecapPeriod period) async {
    if (!period.free && !ref.read(isProProvider)) {
      ref.track(AnalyticsEvent.proGate, {'feature': 'recap_period'});
      await context.push(AppRoutes.pro);
      if (!mounted || !ref.read(isProProvider)) return;
    }
    final recap = _recap.recap;
    if (recap != null) _change(recap.copyWith(period: period));
  }

  Future<void> _pick(Recap recap) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final id = await ref.read(photoLibraryProvider).pick();
      final now = _recap.recap;
      if (id == null || now == null || !mounted) return;
      ref.track(AnalyticsEvent.photoPicked, {'from': 'recap_photo'});
      _recap.recap =
          now.copyWith(photoId: id, align: Alignment.center, zoom: 1);
    } on Object catch (error) {
      debugPrint('Photo picker failed: $error');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _share(Recap recap, RecapData data) async {
    if (data.drawsRoutes) {
      final open = !ref.read(routePrivacyProvider).asked;
      if (!await askRoutePrivacy(context, ref) || !mounted) return;
      // Just hidden: seen before it's shared.
      if (open && ref.read(routePrivacyProvider).hide) return;
    }
    if (recap.needsPro && !ref.read(isProProvider)) {
      final l10n = context.l10n;
      ref.track(AnalyticsEvent.proGate, {'feature': recapNewId});
      final seePro = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.recapProTitle),
          content: Text(l10n.recapProBody),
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
        // Shown before it's shared: it changes.
        _change(recap.free);
      }
      return;
    }
    // Calendar instead of a style that had nothing to draw.
    _recap.recap = recap;
    ref.track(AnalyticsEvent.shareOpen, {'mode': 'recap'});
    unawaited(context.push(AppRoutes.recapShare));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final enabled = ref.watch(recapEnabledProvider);
    ref.listen(recapEnabledProvider, (before, on) {
      if (on && before == false) unawaited(_loadDays());
    });
    final chosen = ref.watch(recapProvider);
    final data = chosen == null || !enabled ? null : ref.recapData(chosen);
    final recap = data == null ? null : chosen!.shownWith(data);
    final ready = _load == _Load.ready && (data?.workouts.isNotEmpty ?? false);
    final share = ready && !_picking ? () => _share(recap!, data!) : null;
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) => BarOrRail(
          title: l10n.recapTitle,
          bar: recap == null ? null : _videoOrImage(l10n, recap, small: true),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: AppPill(label: l10n.actionShare, onPressed: share),
            ),
          ],
          body: !enabled
              ? _Message(l10n.recapOff)
              : recap == null
                  ? const StageLoading()
                  : context.windowShape.hasRail
                      ? StagePage(
                          stage: _stage(context, recap, data!),
                          title: l10n.recapTitle,
                          subtitle: _hint(l10n, recap),
                          padControls: false,
                          controls: [
                            Center(child: _videoOrImage(l10n, recap)),
                            if (_older() case final older?) older,
                            ..._choices(context, recap, data).values,
                          ],
                          footer: AppButton(
                            label: l10n.actionShare,
                            icon: AppIcons.share,
                            onPressed: share,
                          ),
                        )
                      : SafeArea(
                          top: false,
                          child: Column(
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.page,
                                    vertical: AppSpacing.xs,
                                  ),
                                  child: Center(
                                    child: _stage(context, recap, data!),
                                  ),
                                ),
                              ),
                              if (_hint(l10n, recap) case final hint?)
                                Text(
                                  hint,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ..._oneChoice(context, recap, data),
                            ],
                          ),
                        ),
        ),
      ),
    );
  }

  String? _hint(AppLocalizations l10n, Recap recap) =>
      mapColourById(recap.photoId) == null ? l10n.mapDragHint : null;

  /// [small]: on the app bar, between Back and Share.
  Widget _videoOrImage(
    AppLocalizations l10n,
    Recap recap, {
    bool small = false,
  }) =>
      FittedBox(
        fit: BoxFit.scaleDown,
        child: SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: true,
              icon: small ? null : const Icon(AppIcons.video, size: 18),
              label: Text(l10n.videoLabel),
            ),
            ButtonSegment(
              value: false,
              icon: small ? null : const Icon(AppIcons.image, size: 18),
              label: Text(l10n.recapImage),
            ),
          ],
          selected: {recap.video},
          onSelectionChanged: (s) =>
              _recap.recap = recap.copyWith(video: s.single),
        ),
      );

  /// On a phone: the choices of the open tool only, then the tools, so the
  /// picture gets the room (Francisco, 24 Dec 2026).
  List<Widget> _oneChoice(BuildContext context, Recap recap, RecapData data) {
    final l10n = context.l10n;
    final choices = _choices(context, recap, data);
    // Sport goes when there's only one.
    final open = choices.containsKey(_tool) ? _tool : _Tool.style;
    return [
      if (_older() case final older?) older,
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        // Another tool starts from its first choice.
        child:
            Center(key: ValueKey(open), heightFactor: 1, child: choices[open]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Row(
          children: [
            for (final tool in choices.keys)
              Expanded(
                child: _ToolButton(
                  icon: switch (tool) {
                    _Tool.period => AppIcons.calendar,
                    _Tool.sport => AppIcons.pulse,
                    _Tool.style => AppIcons.grid,
                    _Tool.background => AppIcons.image,
                  },
                  label: switch (tool) {
                    _Tool.period => l10n.recapToolPeriod,
                    _Tool.sport => l10n.recapToolSport,
                    _Tool.style => l10n.recapToolStyle,
                    _Tool.background => l10n.recapToolBackground,
                  },
                  selected: tool == open,
                  onTap: () => setState(() => _tool = tool),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.xs),
    ];
  }

  /// Health Connect may hold back what's older: offers to allow it.
  Widget? _older() {
    if (!_misses || _load != _Load.ready) return null;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.recapHistory,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton(
            onPressed: () => unawaited(_allowOlder()),
            child: Text(l10n.recapHistoryAllow),
          ),
        ],
      ),
    );
  }

  Widget _stage(BuildContext context, Recap recap, RecapData data) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: switch (_load) {
        _Load.loading => _Message(
            l10n.recapLoading(
              DateFormat('d MMM', locale).format(recap.span.from),
            ),
            busy: true,
          ),
        _Load.failed => _Message(
            l10n.recapLoadFailed,
            action: l10n.recapRetry,
            onAction: () => unawaited(_loadDays()),
          ),
        _Load.ready when data.workouts.isEmpty => _Message(l10n.recapEmpty),
        _Load.ready => _preview(context, recap),
      },
    );
  }

  Widget _preview(BuildContext context, Recap recap) {
    final photo = mapColourById(recap.photoId) == null
        ? ref.watch(mapPhotoProvider(recap.photoId)).value
        : null;
    final size = photo == null
        ? null
        : Size(photo.width.toDouble(), photo.height.toDouble());
    return Semantics(
      image: true,
      label: context.l10n.recapTitle,
      child: AspectRatio(
        aspectRatio: 9 / 16,
        child: LayoutBuilder(
          // As on the map video: one finger moves the photo, two zoom it,
          // a double tap puts it back.
          builder: (context, box) => GestureDetector(
            onScaleStart:
                size == null ? null : (_) => _zoomAtStart = recap.zoom,
            onScaleUpdate: size == null
                ? null
                : (gesture) {
                    final now = _recap.recap!;
                    final zoom = clampZoom(_zoomAtStart * gesture.scale);
                    _recap.recap = now.copyWith(
                      zoom: zoom,
                      align: dragged(
                        now.align,
                        gesture.focalPointDelta,
                        box.biggest,
                        size,
                        zoom: zoom,
                      ),
                    );
                  },
            onDoubleTap: size == null
                ? null
                : () => _recap.recap =
                    recap.copyWith(zoom: 1, align: Alignment.center),
            child: RecapView(recap: recap),
          ),
        ),
      ),
    );
  }

  Map<_Tool, Widget> _choices(
    BuildContext context,
    Recap recap,
    RecapData data,
  ) {
    final l10n = context.l10n;
    final isPro = ref.watch(isProProvider);
    final span = recap.span;
    final sports = sportsIn([
      for (final a in ref.watch(activitiesProvider).value ?? <Activity>[])
        if (span.dayOf(a.startLocal) != null) sportKindOf(a.sportType),
    ]);
    Widget chip(
      String label, {
      required bool selected,
      required bool pro,
      required VoidCallback? onTap,
    }) =>
        ChoiceChip(
          showCheckmark: false,
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label),
              if (pro && !isPro) ...[
                const SizedBox(width: AppSpacing.xs),
                const ProBadge(),
              ],
            ],
          ),
          selected: selected,
          onSelected: onTap == null ? null : (_) => onTap(),
        );
    final own = mapColourById(recap.photoId) == null;
    // The chosen one stays, to be put back to All.
    final offered = recap.sport == null || sports.contains(recap.sport)
        ? sports
        : [recap.sport!, ...sports];
    return {
      _Tool.period: _Line(
        children: [
          for (final period in RecapPeriod.values)
            if (period != RecapPeriod.lastMonth ||
                recap.period == period ||
                ref.recapMonth().period == period)
              chip(
                _periodName(context, recap, period),
                selected: period == recap.period,
                pro: !period.free,
                onTap: () => unawaited(_choosePeriod(period)),
              ),
        ],
      ),
      if (offered.length > 1)
        _Tool.sport: SportFilter(
          sports: offered,
          selected: recap.sport,
          onChanged: (sport) => _recap.recap = recap.withSport(sport),
        ),
      _Tool.style: _Line(
        children: [
          for (final style in RecapStyle.values)
            chip(
              l10n.recapStyle(
                style == RecapStyle.weeks && data.byMonth
                    ? 'months'
                    : style.name,
              ),
              selected: style == recap.style,
              pro: style != RecapStyle.calendar,
              onTap: style.needsRoutes && !data.hasRoutes
                  ? null
                  : () => _recap.recap = recap.copyWith(style: style),
            ),
        ],
      ),
      _Tool.background: _Line(
        children: [
          BackgroundChoice(
            label: l10n.mapMyPhoto,
            selected: own,
            width: null,
            height: 48,
            onTap: () => unawaited(_pick(recap)),
            child: ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(AppIcons.image, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Text(l10n.mapMyPhoto),
                    if (!isPro) ...[
                      const SizedBox(width: AppSpacing.sm),
                      const ProBadge(),
                    ],
                  ],
                ),
              ),
            ),
          ),
          for (final (i, colour) in mapColours.indexed)
            BackgroundChoice(
              label: l10n.routeBackgroundNumber(i + 1),
              selected: colour.photoId == recap.photoId,
              width: 48,
              height: 48,
              onTap: () =>
                  _recap.recap = recap.copyWith(photoId: colour.photoId),
              child: ColoredBox(color: colour.swatch),
            ),
        ],
      ),
    };
  }

  static String _periodName(
    BuildContext context,
    Recap recap,
    RecapPeriod period,
  ) {
    final from = RecapSpan.of(period, recap.until).from;
    return switch (period) {
      RecapPeriod.month || RecapPeriod.lastMonth => toBeginningOfSentenceCase(
          DateFormat('LLLL', Localizations.localeOf(context).toString())
              .format(from),
        ),
      RecapPeriod.year => '${from.year}',
      _ => context.l10n.recapDays(period.days!),
    };
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colour = selected
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? theme.colorScheme.surfaceContainerHigh
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [
                Icon(icon, size: 24, color: colour),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colour,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of choices that scrolls sideways.
class _Line extends StatelessWidget {
  const _Line({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: Row(spacing: AppSpacing.sm, children: children),
      );
}

/// In the picture's place while there's none.
class _Message extends StatelessWidget {
  const _Message(this.text, {this.busy = false, this.action, this.onAction});

  final String text;
  final bool busy;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 9 / 16,
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                spacing: AppSpacing.lg,
                children: [
                  if (busy) const CircularProgressIndicator(),
                  Semantics(
                    liveRegion: true,
                    child: Text(text, textAlign: TextAlign.center),
                  ),
                  if (action case final action?)
                    TextButton(onPressed: onAction, child: Text(action)),
                ],
              ),
            ),
          ),
        ),
      );
}
