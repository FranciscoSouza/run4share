import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/tab_scroll.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/home/home_screen.dart';

import '../helpers/pump_app.dart';
import '../strava/fakes.dart';

void main() {
  Future<ScrollController> launchScrolled(WidgetTester tester) async {
    final db = testDatabase();
    await tester.runAsync(() async {
      final repo = ActivityRepository(db);
      for (var i = 0; i < 20; i++) {
        await repo.saveManual(
          name: 'Run $i',
          sportType: 'Run',
          startLocal: DateTime.utc(2026, 11, 12 - i % 10, 7, i),
          movingTime: 1800,
          distance: 5000,
        );
      }
    });
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(db: db),
        clockProvider.overrideWithValue(() => testNow),
      ],
    );
    final controller = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    ).read(tabScrollProvider).of(activitiesTab)
      ..jumpTo(1500);
    await tester.pump();
    expect(controller.offset, 1500);
    return controller;
  }

  testWidgets('tapping Activities again scrolls Home to the top', (
    tester,
  ) async {
    final controller = await launchScrolled(tester);
    await tester.tap(find.text('Activities'));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets(
    'iPhone: tapping the status bar scrolls Home to the top',
    (tester) async {
      // A status bar to tap (tests have none by default).
      tester.view.padding = const FakeViewPadding(top: 54 * 3);
      final controller = await launchScrolled(tester);
      tester
          .state<ScaffoldState>(find.byType(Scaffold).first)
          .handleStatusBarTap();
      await tester.pumpAndSettle();
      expect(controller.offset, 0);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('switching tabs keeps the place', (tester) async {
    final controller = await launchScrolled(tester);
    await tester.tap(find.text('My Creations'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activities'));
    await tester.pumpAndSettle();
    expect(controller.offset, 1500);
  });
}
