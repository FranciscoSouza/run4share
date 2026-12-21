import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/templates/template_canvas.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../helpers/pump_app.dart';

void main() {
  setUpAll(initializeDateFormatting);

  test('ids unique, every theme exists, Pro as decided', () {
    expect(storyTemplates.map((t) => t.id).toSet(), hasLength(48));
    for (final t in storyTemplates) {
      expect(themeById(t.themeId), isNotNull, reason: t.id);
    }
    // Three free templates per sport, the rest Pro (Francisco, 4 Dec
    // 2026), plus Good Dog (10 Dec 2026); Pilates two (21 Dec 2026).
    final free = <SportKind, List<String>>{};
    for (final t in storyTemplates) {
      if (!t.pro) (free[t.sport] ??= []).add(t.id);
    }
    expect(free, {
      SportKind.run: ['sunrise-half', 'story-hero', 'left-stack'],
      SportKind.workout: ['gym-hour', 'crossfit-wod', 'kettlebell'],
      SportKind.walk: ['good-dog', 'coast-walk', 'garden-stroll', 'city-walk'],
      SportKind.ride: ['top-line', 'solo-sunrise', 'indoor-trainer'],
      SportKind.hike: ['autumn-trail', 'snowy-pass', 'coastal-cliffs'],
      SportKind.pilates: ['reformer-light', 'mat-and-ring'],
    });
    expect(
      featuredTemplates.map((t) => t.name),
      [
        'Sunrise Half',
        'Gym Hour',
        'Good Dog',
        'Summit Day',
        'Mountain Climb',
        'Studio Flow',
        'Night Run',
        'Race Day',
        'Run Receipt',
        'Coast Walk',
      ],
    );
  });

  test('every template has its picture', () {
    for (final t in storyTemplates) {
      expect(t.photo, 'assets/templates/${t.id}.jpg', reason: t.id);
    }
  });

  test('pictures to choose: its own first, then others from the set', () {
    for (final t in storyTemplates) {
      expect(t.pictures.first, t.id, reason: t.id);
      expect(t.pictures.length, greaterThan(1), reason: t.id);
      expect(t.pictures.toSet(), hasLength(t.pictures.length), reason: t.id);
      for (final p in t.pictures) {
        expect(templatePhotos, contains(p), reason: '${t.id}: $p');
      }
    }
    // The workout templates offer each other's indoor picture.
    expect(templateById('gym-hour')!.pictures, ['gym-hour', 'studio-flow']);
  });

  test('the workout templates fit an activity without distance', () {
    for (final id in ['gym-hour', 'studio-flow']) {
      final t = templateById(id)!;
      expect(t.sport, SportKind.workout);
      expect(t.theme.metrics, isNot(contains(Metric.distance)), reason: id);
    }
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final units in Units.values) {
      testWidgets(
          'featured templates draw in ${locale.languageCode}, ${units.name}', (
        tester,
      ) async {
        for (final template in featuredTemplates) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                ...baseOverrides(),
                unitsAtLaunchProvider.overrideWithValue(units),
              ],
              child: Localizations(
                locale: locale,
                delegates: AppLocalizations.localizationsDelegates,
                child: Center(
                  child: SizedBox(
                    width: 220,
                    height: 391,
                    child: TemplateCanvas(template: template),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull, reason: template.id);
        }
      });
    }
  }
}
