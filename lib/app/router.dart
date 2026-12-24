import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_shell.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/features/activities/activity_form_screen.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/app_icon/app_icon_screen.dart';
import 'package:run4share/features/create/create_screen.dart';
import 'package:run4share/features/create/crop_screen.dart';
import 'package:run4share/features/create/route_background_screen.dart';
import 'package:run4share/features/creations/creation_detail_screen.dart';
import 'package:run4share/features/creations/creations_screen.dart';
import 'package:run4share/features/depth/touch_up_screen.dart';
import 'package:run4share/features/editor/editor_screen.dart';
import 'package:run4share/features/home/home_screen.dart';
import 'package:run4share/features/invite/invite_screen.dart';
import 'package:run4share/features/lab/lab.dart';
import 'package:run4share/features/lab/video_trial_screen.dart';
import 'package:run4share/features/map_video/map_share_screen.dart';
import 'package:run4share/features/map_video/map_video_activity_screen.dart';
import 'package:run4share/features/map_video/map_video_screen.dart';
import 'package:run4share/features/onboarding/onboarding.dart';
import 'package:run4share/features/onboarding/onboarding_screen.dart';
import 'package:run4share/features/photos/photo_step_screen.dart';
import 'package:run4share/features/pro/pro_screen.dart';
import 'package:run4share/features/recap/recap_screen.dart';
import 'package:run4share/features/recap/recap_share_screen.dart';
import 'package:run4share/features/settings/settings_screen.dart';
import 'package:run4share/features/share/saved_screen.dart';
import 'package:run4share/features/share/share_screen.dart';
import 'package:run4share/features/strava/connect_strava_screen.dart';
import 'package:run4share/features/templates/template_activity_screen.dart';
import 'package:run4share/features/templates/template_preview_screen.dart';
import 'package:run4share/features/templates/templates_screen.dart';
import 'package:run4share/features/video/own_video_finish_screen.dart';
import 'package:run4share/features/video/own_video_moment_screen.dart';
import 'package:run4share/features/video/own_video_stats_screen.dart';
import 'package:run4share/features/video/video_activity_screen.dart';
import 'package:run4share/features/video/video_preview_screen.dart';
import 'package:run4share/features/video/video_share_screen.dart';
import 'package:run4share/shared/widgets/side_rail.dart';

/// Route paths, so screens never spell them out.
abstract final class AppRoutes {
  static const activities = '/activities';
  static const creations = '/creations';
  static const settings = '/settings';
  static const appIcon = '/settings/app-icon';

  /// Laboratory only.
  static const videoTrial = '/lab/video';

  static const connectStrava = '/connect/strava';
  static const newActivity = '/activity/new';
  static String editActivity(int id) => '/activity/$id/edit';
  static String choosePhoto(int activityId) => '/create/$activityId/photo';
  static String crop(int activityId, String photoId) =>
      '/create/$activityId/photo/${Uri.encodeComponent(photoId)}';

  /// The crop step for a photo that didn't come from the gallery picker
  /// (a Strava photo from an activity card); Back returns to Home.
  static String cropPicked(int activityId, String photoId) =>
      '/create/$activityId/crop/${Uri.encodeComponent(photoId)}';
  static const editor = '/create/editor';

  /// Painting the cut-out by hand; pops back to the editor.
  static const touchUp = '/create/editor/touch-up';

  /// The activity's route on a background of the user's choice.
  static String routeBackground(int activityId) => '/create/$activityId/route';

  /// The crop step for a photo replacing the editor's (same format);
  /// pops back to the editor.
  static String cropReplace(String photoId) =>
      '/create/editor/photo/${Uri.encodeComponent(photoId)}';
  static const share = '/create/share';
  static String saved(int creationId) => '/saved/$creationId';
  static String creation(int id) => '/creation/$id';
  static const invite = '/invite';
  static const pro = '/pro';
  static String template(String id, {int? activityId}) =>
      '/template/$id${_of(activityId)}';

  /// Every template (Home's See all); with an activity, those it can fill.
  static const templates = '/templates';
  static String templatesFor(int activityId) => '$templates${_of(activityId)}';

  /// Where every post starts: the workout, then what to make of it. Without
  /// an activity it takes the newest.
  static String create({int? activityId}) => '/create${_of(activityId)}';

  static String _of(int? activityId) =>
      activityId == null ? '' : '?activity=$activityId';
  static String templateActivity(String id) => '/template/$id/activity';

  /// The draft as an MP4: a video template, or a photo that moves.
  static const videoShare = '/create/video';

  /// A video template, and choosing its activity; then the editor.
  static String video(String id, {int? activityId}) =>
      '/video/$id${_of(activityId)}';
  static String videoActivity(String id) => '/video/$id/activity';

  /// The user's own clip with their stats: the steps after the picker
  /// ([choosePhoto]), with the clip in `ownVideoProvider`.
  static const ownVideoMoment = '/own-video/moment';
  static const ownVideoStats = '/own-video/stats';
  static const ownVideoFinish = '/own-video/finish';

  /// The introduction; extra `true` replays it from Settings.
  static const onboarding = '/welcome';

  /// A map video: whose route, then (after its background) what shows, then
  /// Share.
  static const mapVideoActivity = '/map-video';
  static const mapVideo = '/create/map';
  static const mapVideoShare = '/create/map/share';

  /// Many workouts in one video or image, then its Share.
  static const recap = '/create/recap';
  static const recapShare = '/create/recap/share';
}

/// The path of the screen on top: a pushed route's own path, not the one
/// underneath it.
String _topPath(RouteMatchList matches) => switch (matches.lastOrNull) {
      final ImperativeRouteMatch pushed => _topPath(pushed.matches),
      _ => matches.fullPath,
    };

/// The workout a page was opened with.
int? _activityOf(GoRouterState state) =>
    int.tryParse(state.uri.queryParameters['activity'] ?? '');

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Two tabs (Activities, My Creations) in a shell, and Settings above it.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: _rootKey,
    // Read once: watching would rebuild the router when it completes.
    initialLocation: ref.read(onboardingDoneProvider)
        ? AppRoutes.activities
        : AppRoutes.onboarding,
    routes: [
      GoRoute(
        path: AppRoutes.templates,
        parentNavigatorKey: _rootKey,
        builder: (context, state) =>
            TemplatesScreen(activityId: _activityOf(state)),
      ),
      GoRoute(
        path: '/create',
        parentNavigatorKey: _rootKey,
        builder: (context, state) =>
            CreateScreen(activityId: _activityOf(state)),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        parentNavigatorKey: _rootKey,
        builder: (context, state) =>
            OnboardingScreen(replay: state.extra == true),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.activities,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.creations,
                builder: (context, state) => const CreationsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.settings,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const SettingsScreen(),
      ),
      if (labVisible)
        GoRoute(
          path: AppRoutes.videoTrial,
          parentNavigatorKey: _rootKey,
          builder: (context, state) =>
              const PhoneWidth(child: VideoTrialScreen()),
        ),
      GoRoute(
        path: AppRoutes.newActivity,
        parentNavigatorKey: _rootKey,
        builder: (context, state) =>
            const PhoneWidth(child: ActivityFormScreen()),
      ),
      GoRoute(
        path: '/activity/:id/edit',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => PhoneWidth(
          child: ActivityFormScreen(
            activityId: int.tryParse(state.pathParameters['id'] ?? ''),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.editor,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const EditorScreen(),
      ),
      GoRoute(
        path: AppRoutes.touchUp,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const PhoneWidth(
          colour: AppColors.neutral0,
          child: TouchUpScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.pro,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const PhoneWidth(
          colour: AppColors.neutral0,
          child: ProScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.appIcon,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const PhoneWidth(child: AppIconScreen()),
      ),
      GoRoute(
        path: AppRoutes.invite,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const PhoneWidth(child: InviteScreen()),
      ),
      GoRoute(
        path: AppRoutes.share,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const ShareScreen(),
      ),
      GoRoute(
        path: AppRoutes.videoShare,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const VideoShareScreen(),
      ),
      GoRoute(
        path: '/saved/:id',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => PhoneWidth(
          child: SavedScreen(
            creationId: int.tryParse(state.pathParameters['id']!) ?? 0,
          ),
        ),
      ),
      GoRoute(
        path: '/creation/:id',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => CreationDetailScreen(
          creationId: int.tryParse(state.pathParameters['id']!) ?? 0,
        ),
      ),
      GoRoute(
        path: '/template/:id',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => TemplatePreviewScreen(
          templateId: state.pathParameters['id']!,
          activityId: _activityOf(state),
        ),
        routes: [
          GoRoute(
            path: 'activity',
            parentNavigatorKey: _rootKey,
            builder: (context, state) => PhoneWidth(
              child: TemplateActivityScreen(
                templateId: state.pathParameters['id']!,
              ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.ownVideoMoment,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const OwnVideoMomentScreen(),
      ),
      GoRoute(
        path: AppRoutes.ownVideoStats,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const OwnVideoStatsScreen(),
      ),
      GoRoute(
        path: AppRoutes.ownVideoFinish,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const OwnVideoFinishScreen(),
      ),
      GoRoute(
        path: AppRoutes.mapVideoActivity,
        parentNavigatorKey: _rootKey,
        builder: (context, state) =>
            const PhoneWidth(child: MapVideoActivityScreen()),
      ),
      GoRoute(
        path: AppRoutes.mapVideo,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const MapVideoScreen(),
      ),
      GoRoute(
        path: AppRoutes.mapVideoShare,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const MapShareScreen(),
      ),
      GoRoute(
        path: AppRoutes.recap,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const RecapScreen(),
      ),
      GoRoute(
        path: AppRoutes.recapShare,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => const RecapShareScreen(),
      ),
      GoRoute(
        path: '/video/:id',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => VideoPreviewScreen(
          templateId: state.pathParameters['id']!,
          activityId: _activityOf(state),
        ),
        routes: [
          GoRoute(
            path: 'activity',
            parentNavigatorKey: _rootKey,
            builder: (context, state) => PhoneWidth(
              child:
                  VideoActivityScreen(templateId: state.pathParameters['id']!),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/create/editor/photo/:photoId',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => CropScreen(
          activityId: 0,
          photoId: state.pathParameters['photoId']!,
          replace: true,
        ),
      ),
      GoRoute(
        path: '/create/:activityId/route',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => RouteBackgroundScreen(
          activityId: int.tryParse(state.pathParameters['activityId']!) ?? 0,
        ),
      ),
      GoRoute(
        path: '/create/:activityId/crop/:photoId',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => CropScreen(
          activityId: int.tryParse(state.pathParameters['activityId']!) ?? 0,
          photoId: state.pathParameters['photoId']!,
        ),
      ),
      GoRoute(
        path: '/create/:activityId/photo',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => PhoneWidth(
          child: PhotoStepScreen(
            activityId: int.tryParse(state.pathParameters['activityId']!) ?? 0,
          ),
        ),
        routes: [
          GoRoute(
            path: ':photoId',
            parentNavigatorKey: _rootKey,
            builder: (context, state) => CropScreen(
              activityId:
                  int.tryParse(state.pathParameters['activityId']!) ?? 0,
              photoId: state.pathParameters['photoId']!,
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.connectStrava,
        parentNavigatorKey: _rootKey,
        builder: (context, state) =>
            const PhoneWidth(child: ConnectStravaScreen()),
      ),
    ],
  );
  // Screen views for analytics (sent only once allowed): the route's
  // path without its IDs, e.g. `create/photo`.
  String? lastScreen;
  void reportScreen() {
    final name = screenName(
      _topPath(router.routerDelegate.currentConfiguration),
    );
    if (name == lastScreen) return;
    lastScreen = name;
    ref.read(analyticsProvider).screen(name);
  }

  router.routerDelegate.addListener(reportScreen);
  ref.onDispose(() {
    router.routerDelegate.removeListener(reportScreen);
    router.dispose();
  });
  return router;
});
