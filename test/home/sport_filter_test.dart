import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/shared/widgets/sport_filter.dart';

import '../helpers/pump_app.dart';
import '../strava/fakes.dart';

void main() {
  Future<void> launch(
    WidgetTester tester,
    List<(String, String)> activities,
  ) async {
    final db = testDatabase();
    await tester.runAsync(() async {
      final repo = ActivityRepository(db);
      for (final (i, (name, sport)) in activities.indexed) {
        await repo.saveManual(
          name: name,
          sportType: sport,
          startLocal: DateTime.utc(2026, 11, 12 - i, 7),
          movingTime: 1800,
          distance: sport == 'Workout' ? null : 5000,
        );
      }
    });
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(db: db),
        clockProvider.overrideWithValue(() => testNow),
      ],
    );
    await tester.pumpAndSettle();
  }

  Finder chip(String text) => find.textContaining(RegExp('^$text  \\d'));

  test('counts: sports present, forms order, other as Workout', () {
    expect(
      sportCounts([
        SportKind.workout,
        SportKind.run,
        SportKind.other,
        SportKind.run,
      ]),
      {SportKind.run: 2, SportKind.workout: 2},
    );
  });

  testWidgets('Home: the sports in the list; one filters the list', (
    tester,
  ) async {
    await launch(tester, [
      ('Morning Run', 'Run'),
      ('Leg Day', 'Workout'),
      ('Tempo Run', 'Run'),
    ]);
    await tester.showOnHome(chip('Workout'));
    expect(chip('All'), findsOneWidget);
    expect(find.text('All  3'), findsOneWidget);
    expect(find.text('Run  2'), findsOneWidget);
    expect(find.text('Workout  1'), findsOneWidget);
    expect(chip('Ride'), findsNothing, reason: 'no rides in the list');

    await tester.tap(chip('Workout'));
    await tester.pumpAndSettle();
    await tester.showOnHome(find.text('Leg Day'));
    expect(find.text('Morning Run'), findsNothing);
    expect(find.text('Tempo Run'), findsNothing);

    await tester.tap(chip('All'));
    await tester.pumpAndSettle();
    await tester.showOnHome(find.text('Tempo Run'));
    expect(find.text('Leg Day'), findsOneWidget);
  });

  testWidgets('Home: one sport only, no filter', (tester) async {
    await launch(tester, [('Morning Run', 'Run'), ('Tempo Run', 'Run')]);
    await tester.showOnHome(find.text('Tempo Run'));
    expect(chip('All'), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);
  });
}
