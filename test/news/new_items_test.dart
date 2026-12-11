import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/pro/free_items.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/features/templates/templates_screen.dart';

import '../analytics/fake_analytics.dart';
import '../helpers/pump_app.dart';
import '../strava/fakes.dart';

void main() {
  group('free items (phase 23)', () {
    test('labels, the neon route and Black & White', () {
      expect(extraIsFree(ExtraKind.label, 'record'), isTrue);
      expect(extraIsFree(ExtraKind.route, 'neon'), isTrue);
      expect(extraIsFree(ExtraKind.route, 'glow'), isFalse);
      expect(extraIsFree(ExtraKind.stamp, 'done'), isFalse);
      expect(extraIsFree(ExtraKind.pace, ''), isFalse);
      expect(effectIsFree(PhotoEffect.blackWhite), isTrue);
      expect(effectIsFree(PhotoEffect.highContrast), isFalse);
      expect(effectIsFree(PhotoEffect.film), isFalse);
      expect(effectIsFree(PhotoEffect.duotone), isFalse);
    });

    test('draftNeedsPro ignores free items', () {
      const base = CreationDraft(
        activityId: 1,
        photoId: 'p',
        format: ShareFormat.story,
        crop: Rect.fromLTWH(0, 0, 1, 1),
        themeId: 'inline-top',
        sticker: StickerPlacement(center: Offset(0.5, 0.5)),
      );
      ExtraSticker extra(ExtraKind kind, String value) => ExtraSticker(
            id: 1,
            kind: kind,
            value: value,
            placement: const StickerPlacement(center: Offset(0.5, 0.5)),
          );
      expect(draftNeedsPro(base), isFalse);
      expect(
        draftNeedsPro(
          base.copyWith(
            extras: [extra(ExtraKind.label, 'record')],
            effect: PhotoEffect.blackWhite,
          ),
        ),
        isFalse,
      );
      expect(
        draftNeedsPro(
          base.copyWith(extras: [extra(ExtraKind.route, 'dotted')]),
        ),
        isTrue,
      );
      expect(
        draftNeedsPro(base.copyWith(effect: PhotoEffect.highContrast)),
        isTrue,
      );
      expect(
        draftNeedsPro(base.copyWith(effect: PhotoEffect.duotone)),
        isTrue,
      );
    });
  });

  group('NEW tags', () {
    const catalogue = {
      'template:sunrise-half': '2.0.0',
      'template:summit-day': '2.0.0',
      'effect:highContrast': '2.0.0',
    };

    ProviderContainer containerAt(
      DateTime now, {
      NewItemsRecord record = const NewItemsRecord(),
      FakeAnalytics? analytics,
    }) {
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDatabase()),
          clockProvider.overrideWithValue(() => now),
          newItemCatalogueProvider.overrideWithValue(catalogue),
          newItemsAtLaunchProvider.overrideWithValue(record),
          analyticsProvider.overrideWithValue(analytics ?? FakeAnalytics()),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('new from the first run of the version, for 30 days', () {
      final first = containerAt(testNow);
      final record = first.read(newItemsProvider);
      expect(record.since['2.0.0'], testNow);
      expect(
        first.read(newItemsProvider.notifier).isNew('effect:highContrast'),
        isTrue,
      );
      expect(
        first.read(newItemsProvider.notifier).isNew('theme:receipt'),
        isFalse,
        reason: 'not in the catalogue',
      );

      final day29 = containerAt(
        testNow.add(const Duration(days: 29)),
        record: record,
      );
      expect(day29.read(newItemsProvider).since['2.0.0'], testNow);
      expect(
        day29.read(newItemsProvider.notifier).isNew('effect:highContrast'),
        isTrue,
      );
      final day30 = containerAt(
        testNow.add(const Duration(days: 30)),
        record: record,
      );
      expect(
        day30.read(newItemsProvider.notifier).isNew('effect:highContrast'),
        isFalse,
      );
    });

    test('used once, no longer new; counted once', () {
      final analytics = FakeAnalytics();
      final container = containerAt(testNow, analytics: analytics);
      final news = container.read(newItemsProvider.notifier)
        ..used('effect:highContrast')
        ..used('effect:highContrast')
        ..used('theme:receipt');
      expect(news.isNew('effect:highContrast'), isFalse);
      expect(news.isNew('template:sunrise-half'), isTrue);
      expect(
        analytics.events.where((e) => e.$1 == AnalyticsEvent.newItemUsed),
        hasLength(1),
      );
      expect(news.anyNew((id) => id.startsWith('effect:')), isFalse);
      expect(news.anyNew((id) => id.startsWith('template:')), isTrue);
    });

    test('the record survives a round trip, and junk reads as empty', () {
      final record = NewItemsRecord(
        since: {'2.0.0': testNow},
        used: {'effect:film'},
      );
      final back = NewItemsRecord.parse(record.toJson());
      expect(back.since['2.0.0'], testNow);
      expect(back.used, {'effect:film'});
      expect(NewItemsRecord.parse('not json').used, isEmpty);
      expect(NewItemsRecord.parse('[1]').since, isEmpty);
      expect(NewItemsRecord.parse(null).since, isEmpty);
    });

    testWidgets('See all: a new Pro template shows NEW and PRO', (
      tester,
    ) async {
      await tester.pumpApp(
        overrides: [
          ...baseOverrides(),
          clockProvider.overrideWithValue(() => testNow),
          newItemCatalogueProvider.overrideWithValue(catalogue),
          proAtLaunchProvider.overrideWithValue(false),
        ],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('See all'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Photos'));
      await tester.pumpAndSettle();
      Finder inGrid(String text) => find.descendant(
            of: find.byType(TemplatesScreen),
            matching: find.text(text),
          );
      Finder inTile(String name, String text) => find.descendant(
            of: find.bySemanticsLabel(RegExp('^$name, ')),
            matching: find.text(text),
          );
      // Sunrise Half (free) and Summit Day (Pro) are new: NEW, and PRO
      // beside it on the Pro one (Francisco, Dec 2026).
      expect(inTile('Sunrise Half', 'NEW'), findsOneWidget);
      expect(inTile('Sunrise Half', 'PRO'), findsNothing);
      expect(inTile('Summit Day', 'NEW'), findsOneWidget);
      expect(inTile('Summit Day', 'PRO'), findsOneWidget);
      expect(inGrid('NEW'), findsNWidgets(2));
      // Another Pro template, further down, still says PRO.
      await tester.scrollUntilVisible(
        find.bySemanticsLabel(RegExp('^Mountain Climb, ')),
        200,
        scrollable: find
            .descendant(
              of: find.byType(TemplatesScreen),
              matching: find.byWidgetPredicate(
                (w) => w is Scrollable && w.axis == Axis.vertical,
              ),
            )
            .first,
      );
      expect(inTile('Mountain Climb', 'PRO'), findsOneWidget);
    });
  });
}
