import 'dart:async';
import 'dart:ui' as ui;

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
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/home/strava_photo_strip.dart';
import 'package:run4share/features/map_video/map_share_screen.dart'
    show mapBackgroundKind;
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_video_view.dart';
import 'package:run4share/features/photos/backgrounds.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/photos/template_pictures.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/privacy/route_privacy_sheet.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/stickers/data_sticker_views.dart';
import 'package:run4share/features/stickers/polyline.dart';
import 'package:run4share/features/stickers/sticker_catalogue.dart';
import 'package:run4share/features/strava/strava_models.dart';
import 'package:run4share/features/templates/template_start.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';
import 'package:run4share/shared/widgets/pills.dart';
import 'package:run4share/shared/widgets/pro_badge.dart';
import 'package:run4share/shared/widgets/sport_filter.dart';
import 'package:run4share/shared/widgets/stage_page.dart';

/// What goes behind the route (Francisco, Dec 2026: tap the route on an
/// activity card). As a video the map draws itself over it, then
/// `MapVideoScreen`; as a photo Next opens the editor, 9:16, with the neon
/// route in the middle. The user's own photos, plain colours, or the
/// template pictures, the activity's sport first.
class RouteBackgroundScreen extends ConsumerStatefulWidget {
  const RouteBackgroundScreen({required this.activityId, super.key});

  final int activityId;

  @override
  ConsumerState<RouteBackgroundScreen> createState() =>
      _RouteBackgroundScreenState();
}

class _RouteBackgroundScreenState extends ConsumerState<RouteBackgroundScreen> {
  bool _video = true;

  /// A photo ID: `map:` or `background:` a colour, `template:` a picture,
  /// or the user's photo.
  String _chosen = mapColours.first.photoId;

  /// Which part of the user's photo is seen, and how far zoomed in.
  Alignment _align = Alignment.center;
  double _zoom = 1;
  double _zoomAtStart = 1;

  /// The Strava photo behind [_chosen], for its border.
  String? _stravaPhoto;
  bool _busy = false;
  bool _details = false;

  bool get _isColour =>
      mapColourById(_chosen) != null || backgroundById(_chosen) != null;
  bool get _isOwn => !_isColour && templatePictureName(_chosen) == null;

  /// The template pictures, those of [activity]'s sport first.
  List<String> _pictures(Activity activity) {
    final sport = filterSport(sportKindOf(activity.sportType));
    final pictures = [
      for (final t in storyTemplates)
        if (t.photo != null) t,
    ];
    return [
      for (final t in pictures)
        if (filterSport(t.sport) == sport) t.id,
      for (final t in pictures)
        if (filterSport(t.sport) != sport) t.id,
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

  void _choose(String photoId, {String? stravaPhoto}) => setState(() {
        _chosen = photoId;
        _stravaPhoto = stravaPhoto;
        _align = Alignment.center;
        _zoom = 1;
      });

  void _setVideo({required bool video}) => setState(() {
        _video = video;
        // Each has its own colours.
        if (_isColour) {
          _chosen =
              video ? mapColours.first.photoId : routeBackgrounds.first.photoId;
        }
      });

  Future<void> _pick() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final id = await ref.read(photoLibraryProvider).pick();
      if (id != null && mounted) _choose(id);
    } on Object catch (error) {
      debugPrint('Photo picker failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _useStrava(Activity activity, StravaPhoto photo) async {
    final id = await fetchStravaPhoto(context, ref, activity, photo);
    if (id != null && mounted) _choose(id, stravaPhoto: photo.id);
  }

  MapVideo _mapVideo(MapVideo? before) =>
      (before != null && before.activityId == widget.activityId
              ? before
              : MapVideo(activityId: widget.activityId, photoId: _chosen))
          .copyWith(photoId: _chosen, align: _align, zoom: _zoom);

  Future<void> _next() async {
    if (!await askRoutePrivacy(context, ref) || !mounted) return;
    if (_video) {
      ref.track(
        AnalyticsEvent.photoPicked,
        {'from': mapBackgroundKind(_chosen)},
      );
      final map = ref.read(mapVideoProvider.notifier);
      map.video = _mapVideo(map.video);
      unawaited(context.push(AppRoutes.mapVideo));
      return;
    }
    setState(() => _busy = true);
    ref
      ..read(templateChoiceProvider.notifier).choose(null)
      ..track(AnalyticsEvent.photoPicked, {
        'from': _isColour
            ? 'route_background'
            : _isOwn
                ? 'route_photo'
                : 'route_picture',
      });
    var crop = const Rect.fromLTWH(0, 0, 1, 1);
    if (_isOwn) {
      final photo = await ref.read(mapPhotoProvider(_chosen).future);
      if (!mounted) return;
      if (photo != null) {
        crop = alignedCrop(_sizeOf(photo), _align, zoom: _zoom);
      }
    }
    await startDraft(
      context,
      ref,
      activityId: widget.activityId,
      photoId: _chosen,
      format: ShareFormat.story,
      crop: crop,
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

  static Size _sizeOf(ui.Image image) =>
      Size(image.width.toDouble(), image.height.toDouble());

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final activity = ref.watch(activityByIdProvider(widget.activityId)).value;
    if (activity != null && !_details) {
      _details = true;
      unawaited(fetchMapDetails(ref, activity));
    }
    final polyline = activity?.polyline;
    final tooShort = polyline != null &&
        visibleRoute(
          decodePolyline(polyline),
          ref.watch(routePrivacyProvider),
        ).isEmpty;
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) => BarOrRail(
          title: l10n.routeBackgroundTitle,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: AppPill(
                label: l10n.actionNext,
                onPressed: polyline == null || tooShort || _busy ? null : _next,
              ),
            ),
          ],
          body: activity == null || polyline == null
              ? const StageLoading()
              : context.windowShape.hasRail
                  ? StagePage(
                      stage: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        child: tooShort
                            ? const RouteTooShort()
                            : _preview(activity, polyline),
                      ),
                      title: l10n.routeBackgroundTitle,
                      subtitle: _isOwn ? l10n.mapDragHint : activity.name,
                      controls: [
                        _videoOrPhoto(context),
                        _choices(context, activity),
                      ],
                      footer: AppButton(
                        label: l10n.actionNext,
                        onPressed: tooShort || _busy ? null : _next,
                      ),
                    )
                  : SafeArea(
                      top: false,
                      child: Column(
                        children: [
                          _videoOrPhoto(context),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xl,
                                vertical: AppSpacing.sm,
                              ),
                              child: Center(
                                child: ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.card),
                                  child: tooShort
                                      ? const RouteTooShort()
                                      : _preview(activity, polyline),
                                ),
                              ),
                            ),
                          ),
                          if (_isOwn)
                            Text(
                              l10n.mapDragHint,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          _choices(context, activity),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }

  Widget _videoOrPhoto(BuildContext context) {
    final l10n = context.l10n;
    return SegmentedButton<bool>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: true,
          icon: const Icon(AppIcons.video, size: 18),
          label: Text(l10n.videoLabel),
        ),
        ButtonSegment(
          value: false,
          icon: const Icon(AppIcons.image, size: 18),
          label: Text(l10n.editorPhoto),
        ),
      ],
      selected: {_video},
      onSelectionChanged: (s) => _setVideo(video: s.single),
    );
  }

  Widget _preview(Activity activity, String polyline) {
    final photo = _isOwn ? ref.watch(mapPhotoProvider(_chosen)).value : null;
    return AspectRatio(
      aspectRatio: 9 / 16,
      child: LayoutBuilder(
        builder: (context, box) => GestureDetector(
          // One finger moves the photo, two also zoom it (feedback,
          // 19 Dec 2026). A double tap puts it back.
          onScaleStart: photo == null ? null : (_) => _zoomAtStart = _zoom,
          onScaleUpdate: photo == null
              ? null
              : (gesture) => setState(() {
                    _zoom = clampZoom(_zoomAtStart * gesture.scale);
                    _align = dragged(
                      _align,
                      gesture.focalPointDelta,
                      box.biggest,
                      _sizeOf(photo),
                      zoom: _zoom,
                    );
                  }),
          onDoubleTap: photo == null
              ? null
              : () => setState(() {
                    _zoom = 1;
                    _align = Alignment.center;
                  }),
          child: _video
              ? MapVideoView(
                  activity: activity,
                  video: _mapVideo(ref.watch(mapVideoProvider)),
                )
              : _Background(
                  photoId: _chosen,
                  cacheWidth: 720,
                  photo: photo,
                  align: _align,
                  zoom: _zoom,
                  child: _Route(
                    polyline: polyline,
                    padding: 0.14,
                    privacy: ref.watch(routePrivacyProvider),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _choices(BuildContext context, Activity activity) {
    final l10n = context.l10n;
    final locked = _video && !ref.watch(isProProvider);
    final photos = activity.source == ActivitySource.strava
        ? photosOf(activity)
        : const <StravaPhoto>[];
    final pixels = (64 * MediaQuery.devicePixelRatioOf(context)).round();
    final colours = [
      if (_video)
        for (final c in mapColours) c.photoId
      else
        for (final b in routeBackgrounds) b.photoId,
    ];
    final pictures = _pictures(activity);
    Widget background(int index, String id, {required double height}) =>
        BackgroundChoice(
          label: l10n.routeBackgroundNumber(index + 1),
          selected: id == _chosen,
          height: height,
          onTap: () => _choose(id),
          child: _Background(photoId: id, cacheWidth: 120),
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Row(
            title: l10n.mapYours,
            locked: locked,
            height: 52,
            itemCount: 1 + photos.length,
            itemBuilder: (context, i) => i == 0
                ? BackgroundChoice(
                    label: l10n.mapMyPhoto,
                    selected: _isOwn && _stravaPhoto == null,
                    width: null,
                    onTap: _pick,
                    child: ColoredBox(
                      color:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(AppIcons.image, size: 20),
                            const SizedBox(width: AppSpacing.sm),
                            Text(l10n.mapMyPhoto),
                          ],
                        ),
                      ),
                    ),
                  )
                : BackgroundChoice(
                    label: l10n.stravaPhotoLabel(i),
                    selected: _stravaPhoto == photos[i - 1].id,
                    onTap: () => _useStrava(activity, photos[i - 1]),
                    child: Image.network(
                      photos[i - 1].url,
                      fit: BoxFit.cover,
                      cacheWidth: pixels,
                      errorBuilder: (context, error, stack) =>
                          const ColoredBox(color: AppColors.neutral90),
                    ),
                  ),
          ),
          _Row(
            title: l10n.mapColours,
            height: 48,
            itemCount: colours.length,
            itemBuilder: (context, i) => background(i, colours[i], height: 48),
          ),
          _Row(
            title: l10n.mapPictures,
            locked: locked,
            height: 72,
            itemCount: pictures.length,
            itemBuilder: (context, i) => background(
              colours.length + i,
              templatePictureId(pictures[i]),
              height: 72,
            ),
          ),
        ],
      ),
    );
  }
}

/// A named row of choices that scrolls sideways.
class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.height,
    required this.itemCount,
    required this.itemBuilder,
    this.locked = false,
  });

  final String title;

  /// Pro, and not bought.
  final bool locked;
  final double height;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Text(title, style: Theme.of(context).textTheme.labelMedium),
                if (locked) ...[
                  const SizedBox(width: AppSpacing.sm),
                  const ProBadge(),
                ],
              ],
            ),
          ),
          SizedBox(
            height: height,
            child: ListView.separated(
              // Another list starts at its beginning.
              key: ValueKey((title, itemCount)),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              itemCount: itemCount,
              separatorBuilder: (context, index) =>
                  const SizedBox(width: AppSpacing.sm),
              itemBuilder: itemBuilder,
            ),
          ),
        ],
      );
}

/// One thing to put behind a route or a recap, with a border when it's chosen.
class BackgroundChoice extends StatelessWidget {
  const BackgroundChoice({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
    this.width = 52,
    this.height = 52,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  /// Null: as wide as [child].
  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: width,
            height: height,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.thumb + 2),
              border: Border.all(
                color: selected ? AppColors.primary70 : Colors.transparent,
                width: 3,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.thumb - 2),
              child: child,
            ),
          ),
        ),
      );
}

/// A colour, a template picture or the user's photo, filling its box.
class _Background extends StatelessWidget {
  const _Background({
    required this.photoId,
    required this.cacheWidth,
    this.photo,
    this.align = Alignment.center,
    this.zoom = 1,
    this.child,
  });

  final String photoId;
  final int cacheWidth;

  /// The user's, decoded.
  final ui.Image? photo;
  final Alignment align;
  final double zoom;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final background = backgroundById(photoId);
    final colour = mapColourById(photoId);
    final picture = templatePictureName(photoId);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (background != null)
          DecoratedBox(decoration: BoxDecoration(gradient: background.gradient))
        else if (colour != null)
          ColoredBox(color: colour.swatch)
        else if (picture != null)
          Image.asset(
            templatePicturePath(picture),
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
          )
        else
          CustomPaint(painter: _PhotoCrop(photo, align, zoom)),
        if (child case final child?) child,
      ],
    );
  }
}

/// The part of [photo] that [alignedCrop] picks, filling the box: the
/// same crop the editor and the map video use.
class _PhotoCrop extends CustomPainter {
  _PhotoCrop(this.photo, this.align, this.zoom);

  final ui.Image? photo;
  final Alignment align;
  final double zoom;

  @override
  void paint(Canvas canvas, Size size) {
    final image = photo;
    if (image == null || size.isEmpty) return;
    final whole = Size(image.width.toDouble(), image.height.toDouble());
    final crop = alignedCrop(
      whole,
      align,
      ratio: size.width / size.height,
      zoom: zoom,
    );
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(
        crop.left * whole.width,
        crop.top * whole.height,
        crop.width * whole.width,
        crop.height * whole.height,
      ),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_PhotoCrop old) =>
      old.photo != photo || old.align != align || old.zoom != zoom;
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
