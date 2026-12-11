import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/app.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/system.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/depth/subject_segmenter.dart';
import 'package:run4share/features/health/health_hub.dart';
import 'package:run4share/features/home/home_screen.dart';
import 'package:run4share/features/lab/lab.dart';
import 'package:run4share/features/onboarding/onboarding.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/photos/strava_photos.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/pro/pro_store.dart';
import 'package:run4share/features/reminders/reminder_service.dart';
import 'package:run4share/features/share/share_actions.dart';
import 'package:run4share/features/strava/strava_config.dart';
import 'package:run4share/features/strava/strava_session_store.dart';
import 'package:run4share/features/video/clip_view.dart';
import 'package:run4share/features/video/loop_clock.dart';
import 'package:run4share/l10n/app_localizations.dart';
import 'package:run4share/shared/widgets/grouped_list.dart';

import '../analytics/fake_analytics.dart';
import '../depth/fake_segmenter.dart';
import '../health/fake_health_hub.dart';
import '../pro/fake_pro_store.dart';
import '../reminders/fake_reminder_service.dart';
import '../share/fake_share_actions.dart';
import 'fake_system_actions.dart';

/// A 390 x 844 phone, the size the design is drawn at.
const phoneSize = Size(390, 844);

const testStravaConfig = StravaConfig(
  clientId: '12345',
  tokenUrl: 'https://token.test',
);

/// Overrides every test needs: no platform storage, a known Strava config.
List<Override> baseOverrides({
  ValueChanged<VideoClip>? onClip,
  bool scenesMove = false,
  MemoryStravaSessionStore? store,
  StravaConfig config = testStravaConfig,
  LabStore? lab,
  AppDatabase? db,
  Directory? folder,
  ShareActions? share,
  SystemActions? system,
  ProStore? pro,
  HealthHub? hub,
  ReminderService? reminders,
  SubjectSegmenter? segmenter,
  bool onboardingDone = true,
  Analytics? analytics,
  bool? analyticsConsent = false,
  RoutePrivacy routePrivacy = const RoutePrivacy(asked: true),
}) =>
    [
      // Answered (no) unless a test is about the question, so Home has no
      // consent card in the way.
      analyticsConsentAtLaunchProvider.overrideWithValue(analyticsConsent),
      // Answered too (show the whole route).
      routePrivacyAtLaunchProvider.overrideWithValue(routePrivacy),
      analyticsProvider.overrideWithValue(analytics ?? FakeAnalytics()),
      // Tests start on Home unless they're about the introduction.
      onboardingDoneAtLaunchProvider.overrideWithValue(onboardingDone),
      stravaSessionStoreProvider.overrideWithValue(
        store ?? MemoryStravaSessionStore(),
      ),
      stravaConfigProvider.overrideWithValue(config),
      labStoreProvider.overrideWithValue(lab ?? MemoryLabStore()),
      appDatabaseProvider.overrideWithValue(db ?? testDatabase()),
      creationsFolderProvider.overrideWithValue(
        () async => folder ?? Directory.systemTemp.createTempSync('creations'),
      ),
      photosFolderProvider.overrideWithValue(
        () async => Directory.systemTemp.createTempSync('photos'),
      ),
      stravaPhotosFolderProvider.overrideWithValue(
        () async => Directory.systemTemp.createTempSync('strava_photos'),
      ),
      // Scenes that loop forever would never settle.
      scenesMoveProvider.overrideWithValue(scenesMove),
      // No video player in tests.
      clipViewProvider.overrideWithValue((clip) {
        onClip?.call(clip);
        return ColoredBox(
          key: ValueKey(clip.path),
          color: const Color(0xFF557799),
        );
      }),
      shareActionsProvider.overrideWithValue(share ?? FakeShareActions()),
      systemActionsProvider.overrideWithValue(system ?? FakeSystemActions()),
      proStoreProvider.overrideWithValue(pro ?? FakeProStore()),
      healthHubProvider.overrideWithValue(hub ?? FakeHealthHub()),
      reminderServiceProvider.overrideWithValue(
        reminders ?? FakeReminderService(),
      ),
      subjectSegmenterProvider.overrideWithValue(segmenter ?? FakeSegmenter()),
    ];

/// A fresh in-memory database.
AppDatabase testDatabase() => AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );

extension PumpApp on WidgetTester {
  Finder get _homeList => find
      .descendant(
        of: find.byType(HomeScreen),
        matching: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      )
      .first;

  /// Back to the top of Home (the header with Settings).
  Future<void> homeToTop() async {
    state<ScrollableState>(_homeList).position.jumpTo(0);
    await pump();
  }

  /// Scrolls Home's list until [finder] is on screen: the templates
  /// carousel fills the first screen, the rest is below it.
  Future<void> showOnHome(Finder finder) async {
    await scrollUntilVisible(finder, 200, scrollable: _homeList);
    await pump();
  }

  /// Opens Connect Strava from Home's "Bring in your workouts" list
  /// (the header has no button since 29 Nov 2026).
  Future<void> connectStravaFromHome() async {
    await showOnHome(stravaConnectOnHome);
    await tap(stravaConnectOnHome);
  }

  void _usePhone() {
    view
      ..physicalSize = phoneSize * 3
      ..devicePixelRatio = 3;
    addTearDown(view.reset);
  }

  /// Pumps the whole app (router, theme, l10n) in [locale].
  /// [locale] null follows the test device (English), like the app
  /// following the phone.
  Future<void> pumpApp({
    Locale? locale,
    List<Override>? overrides,
    bool settle = true,
  }) async {
    _usePhone();
    await pumpWidget(
      ProviderScope(
        overrides: overrides ?? baseOverrides(),
        child: App(locale: locale),
      ),
    );
    if (settle) await pumpAndSettle();
  }

  /// Pumps a single widget with the app's theme and l10n around it.
  Future<void> pumpInApp(Widget child) async {
    _usePhone();
    await pumpWidget(
      ProviderScope(
        overrides: baseOverrides(),
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    );
    await pumpAndSettle();
  }
}

/// Strava's Connect pill in Home's sources list.
final Finder stravaConnectOnHome = find.descendant(
  of: find.widgetWithText(GroupedListTile, 'Strava'),
  matching: find.text('Connect'),
);
