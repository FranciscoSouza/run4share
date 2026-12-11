import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/create/route_background_screen.dart';
import 'package:run4share/features/photos/strava_photos.dart';
import 'package:run4share/features/stickers/polyline.dart';
import 'package:run4share/features/strava/strava_models.dart';
import 'package:run4share/l10n/l10n.dart';

/// Whether [activity] has a route to draw.
bool hasRoute(Activity activity) {
  final polyline = activity.polyline;
  return polyline != null && decodePolyline(polyline).length >= 2;
}

/// Whether [activity]'s card shows the row.
bool hasPhotoRow(Activity activity) =>
    hasRoute(activity) ||
    (activity.source == ActivitySource.strava && photosOf(activity).isNotEmpty);

/// Gets [photo] at full size, with a message while it loads; its photo ID,
/// or null, with a message, when it can't be had.
Future<String?> fetchStravaPhoto(
  BuildContext context,
  WidgetRef ref,
  Activity activity,
  StravaPhoto photo,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  // The full-size image is one Strava request and a download away.
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 3),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(child: Text(l10n.stravaPhotoLoading)),
            ],
          ),
        ),
      ),
    ),
  );
  try {
    final photoId =
        await ref.read(stravaPhotoStoreProvider).download(activity, photo.id);
    navigator.pop();
    return photoId;
  } on Object catch (error) {
    debugPrint('Strava photo failed: $error');
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.stravaPhotoFailed)));
    return null;
  }
}

/// The photos a Strava activity has, as a scrolling row of thumbnails on
/// its card. Tapping one takes that photo, at full size, to the crop
/// step for this activity, skipping the gallery. With a route, the route
/// comes first, the same size: tapping it chooses a background for it.
/// Any activity with a route gets the row, photos or not, Strava or not
/// (Francisco, Dec 2026).
class StravaPhotoStrip extends ConsumerWidget {
  const StravaPhotoStrip({required this.activity, super.key});

  final Activity activity;

  static const _size = 64.0;

  Future<void> _use(
    BuildContext context,
    WidgetRef ref,
    StravaPhoto photo,
  ) async {
    final router = GoRouter.of(context);
    final choice = ref.read(templateChoiceProvider.notifier);
    final analytics = ref.read(analyticsProvider);
    final photoId = await fetchStravaPhoto(context, ref, activity, photo);
    if (photoId == null) return;
    choice.choose(null);
    analytics.event(AnalyticsEvent.photoPicked, {'from': 'strava'});
    unawaited(router.push(AppRoutes.cropPicked(activity.id, photoId)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = activity.source == ActivitySource.strava
        ? photosOf(activity)
        : const <StravaPhoto>[];
    final polyline = activity.polyline;
    final route = hasRoute(activity);
    if (photos.isEmpty && !route) return const SizedBox.shrink();
    final l10n = context.l10n;
    final pixels = (_size * MediaQuery.devicePixelRatioOf(context)).round();
    final offset = route ? 1 : 0;
    return SizedBox(
      height: _size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length + offset,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, i) {
          if (route && i == 0) {
            return RouteThumbnail(
              polyline: polyline!,
              size: _size,
              onTap: () {
                ref.track(AnalyticsEvent.routeOpen);
                unawaited(
                  context.push(AppRoutes.routeBackground(activity.id)),
                );
              },
            );
          }
          final index = i - offset;
          return Semantics(
            button: true,
            label: l10n.stravaPhotoLabel(index + 1),
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => _use(context, ref, photos[index]),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.thumb),
                child: Image.network(
                  photos[index].url,
                  width: _size,
                  height: _size,
                  fit: BoxFit.cover,
                  cacheWidth: pixels,
                  errorBuilder: (context, error, stack) => const ColoredBox(
                    color: AppColors.neutral90,
                    child: SizedBox.square(dimension: _size),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
