import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/photos/backgrounds.dart';
import 'package:run4share/features/photos/template_pictures.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/privacy/route_privacy_sheet.dart';
import 'package:run4share/features/stickers/data_sticker_views.dart';
import 'package:run4share/features/stickers/polyline.dart';
import 'package:run4share/features/stickers/sticker_catalogue.dart';
import 'package:run4share/features/templates/template_start.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/pills.dart';
import 'package:run4share/shared/widgets/sport_filter.dart';

/// The route on a background of the user's choice (Francisco, Dec 2026:
/// tap the route on an activity card). Plain gradients first, then the
/// template pictures of the activity's sport; Next opens the editor, 9:16,
/// with the neon route in the middle.
class RouteBackgroundScreen extends ConsumerStatefulWidget {
  const RouteBackgroundScreen({required this.activityId, super.key});

  final int activityId;

  @override
  ConsumerState<RouteBackgroundScreen> createState() =>
      _RouteBackgroundScreenState();
}

class _RouteBackgroundScreenState extends ConsumerState<RouteBackgroundScreen> {
  /// A photo ID: `background:<name>` or `template:<name>`.
  String _chosen = routeBackgrounds.first.photoId;
  bool _busy = false;

  /// The template pictures for [activity]'s sport, else all of them.
  List<String> _pictures(Activity activity) {
    final sport = filterSport(sportKindOf(activity.sportType));
    final own = [
      for (final t in storyTemplates)
        if (t.photo != null && filterSport(t.sport) == sport) t.id,
    ];
    return own.isNotEmpty
        ? own
        : [
            for (final t in storyTemplates)
              if (t.photo != null) t.id,
          ];
  }

  @override
  void initState() {
    super.initState();
    // Explained before anything is made with the route.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(askRoutePrivacy(context, ref));
    });
  }

  Future<void> _next() async {
    if (!await askRoutePrivacy(context, ref) || !mounted) return;
    setState(() => _busy = true);
    ref
      ..read(templateChoiceProvider.notifier).choose(null)
      ..track(AnalyticsEvent.photoPicked, {
        'from': backgroundById(_chosen) == null
            ? 'route_picture'
            : 'route_background',
      });
    await startDraft(
      context,
      ref,
      activityId: widget.activityId,
      photoId: _chosen,
      format: ShareFormat.story,
      crop: const Rect.fromLTWH(0, 0, 1, 1),
      extras: const [
        ExtraSticker(
          id: 0,
          kind: ExtraKind.route,
          value: 'neon',
          placement: StickerPlacement(center: Offset(0.5, 0.52)),
        ),
      ],
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final activity = ref.watch(activityByIdProvider(widget.activityId)).value;
    final polyline = activity?.polyline;
    final privacy = ref.watch(routePrivacyProvider);
    final tooShort = polyline != null &&
        visibleRoute(decodePolyline(polyline), privacy).isEmpty;
    final pictures = activity == null ? const <String>[] : _pictures(activity);
    final options = [
      for (final b in routeBackgrounds) b.photoId,
      for (final p in pictures) templatePictureId(p),
    ];
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(AppIcons.back, size: 30),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => context.pop(),
            ),
            title: Text(l10n.routeBackgroundTitle),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: AppPill(
                  label: l10n.actionNext,
                  onPressed:
                      polyline == null || tooShort || _busy ? null : _next,
                ),
              ),
            ],
          ),
          body: SafeArea(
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
                      child: AspectRatio(
                        aspectRatio: 9 / 16,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          child: _Background(
                            photoId: _chosen,
                            cacheWidth: 720,
                            child: polyline == null
                                ? null
                                : tooShort
                                    ? Center(
                                        child: Padding(
                                          padding: const EdgeInsets.all(
                                            AppSpacing.xl,
                                          ),
                                          child: Text(
                                            l10n.routeTooShort,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: AppColors.neutral100,
                                            ),
                                          ),
                                        ),
                                      )
                                    : _Route(
                                        polyline: polyline,
                                        padding: 0.14,
                                        privacy: privacy,
                                      ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 112,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                      vertical: AppSpacing.sm,
                    ),
                    itemCount: options.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final id = options[index];
                      final selected = id == _chosen;
                      return Semantics(
                        button: true,
                        selected: selected,
                        label: l10n.routeBackgroundNumber(index + 1),
                        excludeSemantics: true,
                        child: GestureDetector(
                          onTap: () => setState(() => _chosen = id),
                          child: Container(
                            width: 54,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.thumb + 2),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primary70
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.thumb - 2),
                              child: _Background(photoId: id, cacheWidth: 120),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A gradient or a template picture, filling its box.
class _Background extends StatelessWidget {
  const _Background({
    required this.photoId,
    required this.cacheWidth,
    this.child,
  });

  final String photoId;
  final int cacheWidth;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final background = backgroundById(photoId);
    final picture = templatePictureName(photoId);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (background != null)
          DecoratedBox(decoration: BoxDecoration(gradient: background.gradient))
        else if (picture != null)
          Image.asset(
            templatePicturePath(picture),
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
          ),
        if (child case final child?) child,
      ],
    );
  }
}

/// The route in the editor's neon style, fitted with [padding] (a
/// fraction of the width) around it.
class _Route extends StatelessWidget {
  const _Route({
    required this.polyline,
    required this.padding,
    this.privacy = const RoutePrivacy(),
  });

  final String polyline;

  /// The small one on Home is only for the user: always whole.
  final RoutePrivacy privacy;
  final double padding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => Padding(
          padding: EdgeInsets.all(box.maxWidth * padding),
          child: FittedBox(
            child: RouteSticker(
              polyline: polyline,
              privacy: privacy,
              style: RouteStyle.neon,
              colour: defaultColour(ExtraKind.route, 'neon').color,
            ),
          ),
        ),
      );
}

/// The route as a small square on an activity card's photo row; tapping
/// it opens [RouteBackgroundScreen].
class RouteThumbnail extends StatelessWidget {
  const RouteThumbnail({
    required this.polyline,
    required this.size,
    required this.onTap,
    super.key,
  });

  final String polyline;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: context.l10n.routeThumbnailLabel,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.thumb),
            child: SizedBox.square(
              dimension: size,
              child: _Background(
                photoId: routeBackgrounds.first.photoId,
                cacheWidth: 0,
                child: _Route(polyline: polyline, padding: 0.04),
              ),
            ),
          ),
        ),
      );
}
