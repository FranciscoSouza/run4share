import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/sticker_view.dart';
import 'package:run4share/l10n/app_localizations.dart';

import 'sticker_data_test.dart' show activity, format;

void main() {
  setUpAll(initializeDateFormatting);

  Future<void> draw(
    WidgetTester tester,
    String themeId,
    StickerData data,
  ) async {
    // Room for a whole sticker, drawn at canvas units.
    tester.view
      ..physicalSize = const Size(1200, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Localizations(
        locale: const Locale('en'),
        delegates: AppLocalizations.localizationsDelegates,
        child: Center(
          child: UnconstrainedBox(
            child: StickerView(theme: themeById(themeId)!, data: data),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('Pills: date, sport, then only the figures it has', (
    tester,
  ) async {
    await draw(tester, 'pills', stickerDataFor(activity(), format('en')));
    expect(find.text('NOV 12, 2026'), findsOneWidget);
    expect(find.byType(Icon), findsOneWidget, reason: 'the sport');
    for (final label in ['DISTANCE', 'TIME', 'PACE']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('AVG HR'), findsNothing);
    expect(find.text('EFFORT'), findsNothing);

    await draw(
      tester,
      'pills',
      stickerDataFor(
        activity(heartRate: 150, calories: 300, sufferScore: 41),
        format('en'),
      ),
    );
    for (final label in ['CALORIES', 'AVG HR', 'EFFORT']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('Logbook: name, then a row per figure', (tester) async {
    await draw(
      tester,
      'logbook',
      stickerDataFor(
        activity(elevationGain: 84, sufferScore: 41),
        format('en'),
      ),
    );
    expect(find.text('TEST'), findsOneWidget, reason: 'the name');
    for (final label in ['Distance', 'Pace', 'Time', 'Elevation', 'Effort']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Calories'), findsNothing);
  });

  testWidgets('Day Ticket: weekday and date, for any activity', (
    tester,
  ) async {
    await draw(
      tester,
      'day-ticket',
      stickerDataFor(
        activity(sportType: 'WeightTraining', distance: null),
        format('en'),
      ),
    );
    expect(find.text('THURSDAY'), findsOneWidget);
    // The duration joins the date when known (Dec 2026).
    expect(find.textContaining(RegExp(r'^NOV 12, 2026 · \d')), findsOneWidget);
    expect(find.byType(Icon), findsOneWidget);
  });

  testWidgets('Big Time: the duration, big, for any activity', (
    tester,
  ) async {
    final data = stickerDataFor(
      activity(sportType: 'WeightTraining', distance: null),
      format('en'),
    );
    await draw(tester, 'big-time', data);
    expect(find.text('WORKOUT · THURSDAY'), findsOneWidget);
    expect(data.stats[Metric.time], isNotNull);
  });
}
