import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/create_screen.dart';
import 'package:run4share/features/news/whats_new.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../analytics/fake_analytics.dart';
import '../helpers/pump_app.dart';
import '../photos/photo_flow_test.dart' show settle;

void main() {
  test('people updating see it once; new users never', () {
    expect(showWhatsNew(onboardingDone: true, seen: null), isTrue);
    expect(showWhatsNew(onboardingDone: true, seen: '2.1.0'), isTrue);
    expect(showWhatsNew(onboardingDone: true, seen: whatsNewVersion), isFalse);
    expect(showWhatsNew(onboardingDone: false, seen: null), isFalse);
  });

  late AppDatabase db;
  late FakeAnalytics analytics;

  Future<void> launch(
    WidgetTester tester, {
    bool show = true,
    Locale? locale,
  }) async {
    db = testDatabase();
    analytics = FakeAnalytics();
    await tester.pumpApp(
      locale: locale,
      overrides: [
        ...baseOverrides(db: db, analytics: analytics),
        whatsNewAtLaunchProvider.overrideWithValue(show),
      ],
    );
    await settle(tester);
  }

  Future<String?> seen(WidgetTester tester) => tester.runAsync<String?>(
        () async => await db.readPreference(whatsNewPreference),
      );

  testWidgets('closing it: gone, and remembered', (tester) async {
    await launch(tester);
    expect(find.text("What's new"), findsOneWidget);
    expect(await seen(tester), isNull, reason: 'stays until closed');
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    expect(find.text("What's new"), findsNothing);
    expect(await seen(tester), whatsNewVersion);
    expect(analytics.last(AnalyticsEvent.whatsNew), {'action': 'close'});
  });

  testWidgets('its button opens Create', (tester) async {
    await launch(tester);
    expect(
      find.text('Your whole month in one 10-second video'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try it now'));
    await settle(tester);
    expect(find.byType(CreateScreen), findsOneWidget);
    expect(await seen(tester), whatsNewVersion);
    expect(analytics.last(AnalyticsEvent.whatsNew), {'action': 'create'});
  });

  testWidgets('not there otherwise', (tester) async {
    await launch(tester, show: false);
    expect(find.text("What's new"), findsNothing);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('fits a small phone with large text, $locale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await launch(tester, locale: locale);
      tester.view.physicalSize = const Size(360, 640) * 3;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
