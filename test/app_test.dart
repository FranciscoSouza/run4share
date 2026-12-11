import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/app_info.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/platform.dart';
import 'package:run4share/features/creations/creations_screen.dart';
import 'package:run4share/features/home/home_screen.dart';
import 'package:run4share/features/settings/settings_screen.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/shared/widgets/logo.dart';

import 'helpers/pump_app.dart';

void main() {
  group('App', () {
    testWidgets('opens on Activities with no source connected', (
      tester,
    ) async {
      await tester.pumpApp();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(AppLogo), findsOneWidget);
      // No Connect Strava in the header: the sources list has it.
      expect(find.text('Connect Strava'), findsNothing);
      expect(find.text('Make posts like these'), findsOneWidget);
      await tester.showOnHome(find.text('Add activity manually'));
      expect(find.text('Bring in your workouts'), findsOneWidget);
      expect(stravaConnectOnHome, findsOneWidget);
      expect(find.text('Strava'), findsOneWidget);
      // Tests run as Android: Health Connect only.
      expect(find.text('Apple Health'), findsNothing);
      expect(find.text('Health Connect'), findsOneWidget);
      expect(find.text('Add activity manually'), findsOneWidget);
      expect(find.text('Activities'), findsOneWidget);
      expect(find.text('My Creations'), findsOneWidget);
    });

    testWidgets('on iPhone: Apple Health, no Health Connect', (tester) async {
      await tester.pumpApp(
        overrides: [
          ...baseOverrides(),
          platformProvider.overrideWithValue(TargetPlatform.iOS),
        ],
      );
      await tester.showOnHome(find.text('Add activity manually'));
      expect(find.text('Apple Health'), findsOneWidget);
      expect(find.text('Health Connect'), findsNothing);

      await tester.homeToTop();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Apple Health'), findsOneWidget);
      expect(find.text('Health Connect'), findsNothing);
    });

    testWidgets('My Creations tab shows the empty state and leads back', (
      tester,
    ) async {
      await tester.pumpApp();

      await tester.tap(find.text('My Creations'));
      await tester.pumpAndSettle();

      expect(find.byType(CreationsScreen), findsOneWidget);
      expect(find.text('No creations'), findsOneWidget);
      expect(find.text('Nothing here yet'), findsOneWidget);

      await tester.tap(find.text('Create your first image'));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('the header stays pinned while Home scrolls', (tester) async {
      await tester.pumpApp();
      await tester.showOnHome(find.text('Add activity manually'));
      expect(find.byTooltip('Settings'), findsOneWidget);
      expect(stravaConnectOnHome, findsOneWidget);
    });

    testWidgets('gear opens Settings and back returns to the tab', (
      tester,
    ) async {
      await tester.pumpApp();

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Settings lists every section and the version', (
      tester,
    ) async {
      await tester.pumpApp();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      for (final text in [
        'WORKOUT SOURCES',
        'PURCHASE',
        'PREFERENCES',
        'run4share Pro',
        'Follows your phone · English',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }

      for (final text in ['PRIVACY', 'Privacy policy', 'HELP', 'ABOUT']) {
        await tester.scrollUntilVisible(find.text(text), 200);
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final version = find.text('run4share ${AppInfo.version}');
      await tester.scrollUntilVisible(version, 200);
    });

    testWidgets('units toggle switches to miles', (tester) async {
      await tester.pumpApp();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SettingsScreen)),
      );
      expect(container.read(unitsProvider), Units.km);

      await tester.tap(find.text('mi'));
      await tester.pumpAndSettle();

      expect(container.read(unitsProvider), Units.mi);
    });
  });
}
