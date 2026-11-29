import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/analytics/analytics_ask_card.dart';
import 'package:run4share/features/settings/settings_screen.dart';

import '../helpers/pump_app.dart';
import '../photos/photo_flow_test.dart' show settle;
import 'fake_analytics.dart';

void main() {
  test('event names fit Firebase: snake_case, 40 characters, unique', () {
    final ids = [for (final e in AnalyticsEvent.values) e.id];
    for (final id in ids) {
      expect(id, matches(RegExp(r'^[a-z][a-z0-9_]{0,39}$')), reason: id);
      expect(id, isNot(startsWith('firebase_')));
    }
    expect(ids.toSet().length, ids.length);
    expect(AnalyticsEvent.templateOpen.id, 'template_open');
  });

  test('screen names leave route parameters out', () {
    expect(screenName('/activities'), 'activities');
    expect(screenName('/create/:activityId/photo/:photoId'), 'create/photo');
    expect(screenName('/template/:id/activity'), 'template/activity');
    expect(screenName('/'), 'root');
  });

  group('asking once', () {
    late FakeAnalytics analytics;
    late AppDatabase db;

    Future<void> launch(WidgetTester tester, {bool? consent}) async {
      analytics = FakeAnalytics();
      db = testDatabase();
      await tester.pumpApp(
        overrides: baseOverrides(
          analytics: analytics,
          analyticsConsent: consent,
          db: db,
        ),
      );
    }

    testWidgets('not asked yet: the card is on Home; Allow turns it on', (
      tester,
    ) async {
      await launch(tester);
      expect(find.byType(AnalyticsAskCard), findsOneWidget);
      expect(find.text('Help improve run4share?'), findsOneWidget);
      expect(analytics.enabled, isNull, reason: 'nothing before an answer');

      await tester.tap(find.text('Allow'));
      await settle(tester);
      expect(analytics.enabled, isTrue);
      expect(find.text('Help improve run4share?'), findsNothing);
      expect(
        await tester.runAsync(
          () => db.readPreference(analyticsConsentPreference),
        ),
        'true',
      );
      // Properties follow once allowed; never workout data.
      expect(analytics.properties['is_pro'], 'false');
      expect(analytics.properties['sources'], 'none');
    });

    testWidgets('No thanks: off, the card goes, nothing counted', (
      tester,
    ) async {
      await launch(tester);
      await tester.tap(find.text('No thanks'));
      await settle(tester);
      expect(analytics.enabled, isFalse);
      expect(find.byType(AnalyticsAskCard), findsNothing);
      expect(analytics.names, isNot(contains(AnalyticsEvent.analyticsAsked)));
      expect(analytics.properties, isEmpty);
    });

    testWidgets('answered before: no card', (tester) async {
      await launch(tester, consent: true);
      expect(find.byType(AnalyticsAskCard), findsNothing);
    });

    testWidgets('Settings switch changes the answer', (tester) async {
      await launch(tester, consent: false);
      await tester.tap(find.byTooltip('Settings'));
      await settle(tester);
      final row = find.text('Help improve run4share');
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
      await settle(tester);
      await tester.tap(row);
      await settle(tester);
      expect(analytics.enabled, isTrue);
      await tester.tap(row);
      await settle(tester);
      expect(analytics.enabled, isFalse);
    });
  });

  testWidgets('screens are reported by route, without IDs', (tester) async {
    final analytics = FakeAnalytics();
    await tester.pumpApp(overrides: baseOverrides(analytics: analytics));
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    expect(analytics.screens, containsAllInOrder(['activities', 'settings']));
  });

  testWidgets('a tapped template is counted with its ID', (tester) async {
    final analytics = FakeAnalytics();
    await tester.pumpApp(overrides: baseOverrides(analytics: analytics));
    await tester.tap(find.bySemanticsLabel(RegExp('^Sunrise Half, ')).first);
    await settle(tester);
    expect(analytics.last(AnalyticsEvent.templateOpen), {
      'template_id': 'sunrise-half',
      'from': 'home',
    });
  });
}
