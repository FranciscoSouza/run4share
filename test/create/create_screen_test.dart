import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/activity_form_screen.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/create_screen.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/create/route_background_screen.dart';
import 'package:run4share/features/editor/editor_screen.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/home/home_screen.dart';
import 'package:run4share/features/map_video/map_video_view.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/pro/pro_screen.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/templates/template_activity_screen.dart';
import 'package:run4share/features/templates/template_cards.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/templates/templates_screen.dart';
import 'package:run4share/features/video/video_preview_screen.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../analytics/fake_analytics.dart';
import '../helpers/pump_app.dart';
import '../photos/photo_flow_test.dart' as flow show settle;

/// Long enough for the page under it to be gone.
Future<void> settle(WidgetTester tester, {int rounds = 20}) =>
    flow.settle(tester, rounds: rounds);

void main() {
  late AppDatabase db;
  late FakeAnalytics analytics;

  final run = sampleActivityFor(SportKind.run, name: 'Morning Run').copyWith(
    id: 1,
    startLocal: DateTime.utc(2026, 12, 10, 7),
  );
  final strength =
      sampleActivityFor(SportKind.workout, name: 'Leg Day').copyWith(
    id: 2,
    startLocal: DateTime.utc(2026, 12, 9, 7),
  );

  Future<void> launch(
    WidgetTester tester, {
    List<Activity>? activities,
    Locale? locale,
  }) async {
    db = testDatabase();
    analytics = FakeAnalytics();
    await tester.runAsync(() async {
      for (final a in activities ?? [run, strength]) {
        await db.into(db.activities).insert(a);
      }
    });
    await tester.pumpApp(
      locale: locale,
      overrides: [
        ...baseOverrides(db: db, analytics: analytics),
        newItemCatalogueProvider.overrideWithValue(const {}),
      ],
    );
    await settle(tester);
  }

  Finder tile(String name) => find.bySemanticsLabel(RegExp('^$name, '));

  testWidgets('the button takes the newest workout; X goes back', (
    tester,
  ) async {
    await launch(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    expect(find.byType(CreateScreen), findsOneWidget);
    expect(find.text('Morning Run'), findsOneWidget);
    expect(find.text('Map video'), findsOneWidget);
    expect(find.text('Your photo or video'), findsOneWidget);
    expect(find.text('Start from a template'), findsOneWidget);
    expect(analytics.last(AnalyticsEvent.createOpen), {'from': 'tab'});
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('the tab beside it still opens My Creations', (tester) async {
    await launch(tester);
    await tester.tap(find.text('My Creations'));
    await settle(tester);
    expect(find.byType(HomeScreen), findsNothing);
    await tester.tap(find.text('Create'));
    await settle(tester);
    expect(find.byType(CreateScreen), findsOneWidget);
  });

  testWidgets('tapping a workout opens it there; Change takes another', (
    tester,
  ) async {
    await launch(tester);
    await tester.showOnHome(find.text('Leg Day'));
    await tester.tap(find.text('Leg Day'));
    await settle(tester);
    // No route: no map, and only templates it can fill.
    expect(find.text('Leg Day'), findsOneWidget);
    expect(find.byType(MapVideoView), findsNothing);
    expect(find.text('Your photo or video'), findsOneWidget);
    expect(tile('Lift Off'), findsOneWidget);
    expect(tile('Above the Clouds'), findsNothing);

    await tester.tap(find.bySemanticsLabel(RegExp('^Change: Leg Day')));
    await settle(tester);
    await tester.tap(find.text('Morning Run'));
    await settle(tester);
    expect(find.byType(MapVideoView), findsOneWidget);
    expect(find.text('Leg Day'), findsNothing);
  });

  testWidgets('the map goes on with this workout', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Create'));
    await settle(tester);
    await tester.tap(find.text('Map video'));
    await settle(tester);
    expect(
      tester
          .widget<RouteBackgroundScreen>(find.byType(RouteBackgroundScreen))
          .activityId,
      1,
    );
    expect(analytics.last(AnalyticsEvent.createChoice), {'kind': 'map'});
  });

  testWidgets("a moving template has this workout's figures: no asking again", (
    tester,
  ) async {
    await launch(tester);
    await tester.tap(find.text('Create'));
    await settle(tester);
    await tester.tap(tile('Above the Clouds'));
    await settle(tester);
    expect(find.byType(VideoPreviewScreen), findsOneWidget);
    expect(find.text('Your workout · 9:16 · 6 seconds'), findsOneWidget);
    expect(find.text('Choose one of your activities'), findsNothing);
    await tester.tap(find.text('Use this template'));
    await settle(tester);
    expect(find.byType(EditorScreen), findsOneWidget);
    final draft = ProviderScope.containerOf(
      tester.element(find.byType(EditorScreen)),
    ).read(creationDraftProvider);
    expect(draft!.activityId, 1);
    expect(draft.photoId, 'video:above-the-clouds');
  });

  testWidgets('See all keeps the workout, for still ones too', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Create'));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('See all'),
      100,
      scrollable: find
          .descendant(
            of: find.byType(CreateScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('See all'));
    await settle(tester);
    expect(find.byType(TemplatesScreen), findsOneWidget);
    await tester.tap(find.text('Still'));
    await settle(tester);
    await tester.tap(tile('Sunrise Half'));
    await settle(tester);
    expect(find.textContaining('Your workout · 9:16'), findsOneWidget);
    await tester.tap(find.text('Use this template'));
    await settle(tester);
    await tester.tap(find.text("Use the template's picture"));
    await settle(tester);
    expect(find.byType(TemplateActivityScreen), findsNothing);
    expect(find.byType(EditorScreen), findsOneWidget);
  });

  testWidgets('a Pro template still asks for Pro', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Create'));
    await settle(tester);
    final card = cardsFor(
      run,
      ActivityFormat(
        l10n: lookupAppLocalizations(const Locale('en')),
        locale: 'en',
        units: Units.km,
      ),
      isPro: false,
    ).firstWhere((c) => c.locked(isPro: false));
    await tester.dragUntilVisible(
      tile(card.name),
      find
          .descendant(
            of: find.byType(CreateScreen),
            matching: find.byType(ListView),
          )
          .last,
      const Offset(-100, 0),
    );
    await settle(tester);
    await tester.tap(tile(card.name));
    await settle(tester);
    await tester.tap(find.text('Use this template'));
    await settle(tester);
    expect(find.byType(ProScreen), findsOneWidget);
  });

  testWidgets('no workouts yet: add one', (tester) async {
    await launch(tester, activities: const []);
    await tester.tap(find.text('Create'));
    await settle(tester);
    expect(find.textContaining('starts from a workout'), findsOneWidget);
    await tester.tap(find.text('Add activity manually'));
    await settle(tester);
    expect(find.byType(ActivityFormScreen), findsOneWidget);
  });

  test('every template listed for a workout can be filled with it', () {
    for (final activity in [run, strength]) {
      final format = ActivityFormat(
        l10n: lookupAppLocalizations(const Locale('en')),
        locale: 'en',
        units: Units.km,
      );
      final data = stickerDataFor(activity, format);
      final cards = cardsFor(activity, format, isPro: false);
      expect(cards.map((c) => c.itemId).toSet(), hasLength(cards.length));
      expect(cards.length, greaterThan(10));
      expect(cards.first.sport, sportKindOf(activity.sportType));
      expect(cards.first.locked(isPro: false), isFalse);
      for (final c in cards) {
        expect(c.missing(format.l10n, data), isNull, reason: c.name);
      }
      expect(storyTemplates, isNotEmpty);
    }
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('fits a small phone with large text: $locale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await launch(tester, locale: locale);
      tester.view
        ..physicalSize = const Size(360, 640) * 3
        ..devicePixelRatio = 3;
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(FloatingActionButton));
      await settle(tester);
      expect(find.byType(CreateScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  }
}
