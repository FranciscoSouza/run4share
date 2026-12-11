import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/platform.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/create_screen.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/health/health_connect_sync.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/reminders/reminders.dart';
import 'package:run4share/features/settings/settings_screen.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../analytics/fake_analytics.dart';
import '../health/fake_health_hub.dart';
import '../helpers/pump_app.dart';
import '../photos/fake_photo_library.dart';
import '../photos/photo_flow_test.dart' show settle;
import '../strava/fakes.dart';
import 'fake_reminder_service.dart';

const _question = 'Want a nudge after your next workout?';

void main() {
  group('sentences', () {
    String say(String language, String key, {Units units = Units.km}) {
      final texts = reminderTextsFor(
        lookupAppLocalizations(Locale(language)),
        language,
        units,
      );
      return texts.sentences[key]!
          .replaceAll('{distance}', '10${texts.decimal}02 ${texts.unit}');
    }

    test('as designed, in every language', () {
      expect(
        say('en', 'run.morning.distance'),
        'Your 10.02 km morning run is ready to share.',
      );
      expect(
        say('en', 'ride.evening.distance', units: Units.mi),
        'Your 10.02 mi evening ride is ready to share.',
      );
      expect(
        say('en', 'workout.lunch.plain'),
        'Your lunch workout is ready to share.',
      );
      expect(
        say('pt', 'run.morning.distance'),
        'Sua corrida da manhã de 10,02 km está pronta para compartilhar.',
      );
      expect(
        say('es', 'hike.afternoon.distance'),
        'Tu ruta de senderismo de la tarde de 10,02 km está lista para '
        'compartir.',
      );
      expect(
        say('fr', 'walk.morning.distance'),
        'Votre marche du matin de 10,02 km est prête à partager.',
      );
      expect(
        say('de', 'run.morning.distance'),
        'Dein Morgenlauf über 10,02 km ist bereit zum Teilen.',
      );
    });

    test('every sport and part of the day has both sentences', () {
      for (final locale in AppLocalizations.supportedLocales) {
        final texts = reminderTextsFor(
          lookupAppLocalizations(locale),
          locale.toString(),
          Units.km,
        );
        expect(texts.sentences, hasLength(50));
        for (final MapEntry(:key, :value) in texts.sentences.entries) {
          expect(value.contains('{distance}'), key.endsWith('.distance'));
          expect(value, isNot(contains('  ')));
        }
      }
    });
  });

  late AppDatabase db;
  late FakeReminderService service;
  late FakeHealthHub hub;
  late FakeAnalytics analytics;
  late ProviderContainer container;
  late FakePhotoLibrary photos;

  Future<void> pump(
    WidgetTester tester, {
    bool connected = true,
    bool on = false,
    bool? consent = false,
    void Function()? before,
  }) async {
    db = testDatabase();
    service = FakeReminderService()..isAllowed = on;
    hub = FakeHealthHub()
      ..access = connected
      ..backgroundAccess = on;
    analytics = FakeAnalytics();
    photos = FakePhotoLibrary();
    before?.call();
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(
          db: db,
          hub: hub,
          reminders: service,
          analytics: analytics,
          analyticsConsent: consent,
        ),
        healthConnectAtLaunchProvider.overrideWithValue(connected),
        remindersAtLaunchProvider.overrideWithValue(on),
        platformProvider.overrideWithValue(TargetPlatform.iOS),
        clockProvider.overrideWithValue(() => testNow),
        photoLibraryProvider.overrideWithValue(photos),
      ],
      settle: false,
    );
    await settle(tester);
    container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
  }

  /// The Saved screen, as after saving an image.
  Future<void> openSaved(WidgetTester tester) async {
    unawaited(container.read(routerProvider).push(AppRoutes.saved(1)));
    await settle(tester, rounds: 20);
  }

  testWidgets('asked after saving, once; the phone only after Yes', (
    tester,
  ) async {
    await pump(tester, consent: null);
    await openSaved(tester);
    expect(find.text(_question), findsOneWidget);
    expect(service.asked, 0);
    expect(find.text('Help improve run4share?'), findsNothing);

    await tester.tap(find.text('Yes, let me know'));
    await settle(tester);
    expect(service.asked, 1);
    expect(service.running, isTrue);
    expect(hub.backgroundAccess, isTrue);
    expect(container.read(remindersProvider), isTrue);
    expect(
      find.text('You’ll hear from us after your next workout.'),
      findsOneWidget,
    );
    expect(analytics.last(AnalyticsEvent.reminder), {
      'value': 'on',
      'from': 'ask',
    });

    // The analytics question waits for a later post.
    container.read(routerProvider).go(AppRoutes.activities);
    await settle(tester);
    await openSaved(tester);
    expect(find.text(_question), findsNothing);
    expect(find.text('Help improve run4share?'), findsOneWidget);
  });

  testWidgets('Not now: nothing is asked or started, nor asked again', (
    tester,
  ) async {
    await pump(tester);
    await openSaved(tester);
    await tester.tap(find.text('Not now'));
    await settle(tester);
    expect(service.asked, 0);
    expect(service.running, isFalse);
    container.read(routerProvider).go(AppRoutes.activities);
    await settle(tester);
    await openSaved(tester);
    expect(find.text(_question), findsNothing);
  });

  testWidgets('not asked without a health source', (tester) async {
    await pump(tester, connected: false);
    await openSaved(tester);
    expect(find.text(_question), findsNothing);
  });

  testWidgets('notifications refused: says so, stays off', (tester) async {
    await pump(tester, before: () => service.grant = false);
    await openSaved(tester);
    await tester.tap(find.text('Yes, let me know'));
    await settle(tester);
    expect(container.read(remindersProvider), isFalse);
    expect(service.running, isFalse);
    await tester.tap(find.text('Open Settings'));
    await settle(tester);
    expect(service.settingsOpened, 1);
  });

  testWidgets('Background App Refresh off: on, and says what is missing', (
    tester,
  ) async {
    await pump(tester, before: () => service.wakes = false);
    await openSaved(tester);
    await tester.tap(find.text('Yes, let me know'));
    await settle(tester);
    expect(container.read(remindersProvider), isTrue);
    expect(find.textContaining('Background App Refresh'), findsOneWidget);
    await tester.tap(find.text('Open Settings'));
    await settle(tester);
    expect(service.settingsOpened, 1);
  });

  Future<void> toggleInSettings(WidgetTester tester) async {
    unawaited(container.read(routerProvider).push(AppRoutes.settings));
    await settle(tester);
    final row = find.text('Workout reminders');
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(row);
    await settle(tester);
    await tester.tap(row);
    await settle(tester);
  }

  testWidgets('Settings: on connects the health source first', (tester) async {
    await pump(tester, connected: false);
    await toggleInSettings(tester);
    expect(container.read(healthConnectProvider).connected, isTrue);
    expect(container.read(remindersProvider), isTrue);
    expect(
      await tester.runAsync(() => db.readPreference(remindersPreference)),
      'true',
    );
    await tester.tap(find.text('Workout reminders'));
    await settle(tester);
    expect(container.read(remindersProvider), isFalse);
    expect(service.running, isFalse);
  });

  testWidgets('no switch where the phone cannot notice workouts', (
    tester,
  ) async {
    await pump(tester, before: () => hub.background = false);
    unawaited(container.read(routerProvider).push(AppRoutes.settings));
    await settle(tester);
    await tester.fling(
      find.byType(SettingsScreen),
      const Offset(0, -300),
      500,
    );
    await settle(tester);
    expect(find.text('Units'), findsOneWidget);
    expect(find.text('Workout reminders'), findsNothing);
  });

  testWidgets('at start-up: new texts, or off when the phone says no', (
    tester,
  ) async {
    await pump(tester, on: true);
    expect(service.running, isTrue);
    expect(service.texts?.unit, 'km');
    unawaited(container.read(unitsProvider.notifier).select(Units.mi));
    await settle(tester);
    expect(service.texts?.unit, 'mi');

    service.isAllowed = false;
    unawaited(container.read(remindersProvider.notifier).refresh());
    await settle(tester);
    expect(container.read(remindersProvider), isFalse);
    expect(service.running, isFalse);
  });

  testWidgets('workouts already in the app are not announced', (tester) async {
    await pump(
      tester,
      on: true,
      before: () => hub.all = [
        hubRun(id: 'new', start: testNow.subtract(const Duration(hours: 2))),
        hubRun(id: 'old', start: testNow.subtract(const Duration(days: 9))),
      ],
    );
    unawaited(container.read(healthConnectProvider.notifier).sync());
    await settle(tester);
    await settle(tester);
    expect(service.seenIds.toSet(), {'new'});
  });

  testWidgets('disconnecting the health source turns reminders off', (
    tester,
  ) async {
    await pump(tester, on: true);
    unawaited(container.read(healthConnectProvider.notifier).disconnect());
    await settle(tester);
    expect(container.read(remindersProvider), isFalse);
    expect(service.running, isFalse);
  });

  testWidgets('a tap opens that workout, copying it first', (tester) async {
    await pump(tester, on: true);
    container.read(templateChoiceProvider.notifier).choose('race-day');
    hub.all = [
      hubRun(id: 'w1', start: testNow.subtract(const Duration(hours: 1))),
    ];
    service.tapNotification('w1');
    await settle(tester, rounds: 20);
    final activity = await tester.runAsync(
      () => container
          .read(activityRepositoryProvider)
          .bySourceId(ActivitySource.appleHealth, 'w1'),
    );
    expect(activity, isNotNull);
    // The same as tapping its card: Create, with that workout.
    expect(
      tester.widget<CreateScreen>(find.byType(CreateScreen)).activityId,
      activity!.id,
    );
    expect(photos.picks, 0);
    expect(container.read(templateChoiceProvider), isNull);
    expect(analytics.names, contains(AnalyticsEvent.reminderOpen));
  });

  testWidgets('a tap that started the app does the same', (tester) async {
    await pump(
      tester,
      on: true,
      before: () {
        service.openedId = 'w1';
        hub.all = [
          hubRun(id: 'w1', start: testNow.subtract(const Duration(hours: 1))),
        ];
      },
    );
    await settle(tester, rounds: 20);
    expect(find.byType(CreateScreen), findsOneWidget);
  });

  testWidgets('a workout deleted since: Home', (tester) async {
    await pump(tester, on: true);
    service.tapNotification('gone');
    await settle(tester, rounds: 20);
    expect(photos.picks, 0);
    expect(tester.takeException(), isNull);
  });
}
