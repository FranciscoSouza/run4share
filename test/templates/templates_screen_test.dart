import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/templates/template_preview_screen.dart';
import 'package:run4share/features/templates/templates_screen.dart';

import '../helpers/pump_app.dart';

void main() {
  Future<void> openSeeAll(WidgetTester tester, {bool pro = false}) async {
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(),
        proAtLaunchProvider.overrideWithValue(pro),
        // No NEW tags, which would show instead of PRO.
        newItemCatalogueProvider.overrideWithValue(const {}),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Photos'));
    await tester.pumpAndSettle();
    expect(find.byType(TemplatesScreen), findsOneWidget);
  }

  // The grid, not the sport filter's sideways row.
  Finder grid() => find.descendant(
        of: find.byType(TemplatesScreen),
        matching: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      );

  Finder tile(String name) => find.bySemanticsLabel(RegExp('^$name, '));

  testWidgets('every template, two columns, badges only when locked', (
    tester,
  ) async {
    await openSeeAll(tester);
    // Two columns: the first two tiles share a row.
    final first = tester.getRect(tile('Sunrise Half'));
    final second = tester.getRect(tile('Gym Hour'));
    expect(second.top, first.top);
    expect(second.left, greaterThan(first.right));
    // PRO only on the Pro templates.
    for (final template in storyTemplates) {
      await tester.scrollUntilVisible(
        tile(template.name),
        200,
        scrollable: grid(),
      );
      expect(tile(template.name), findsOneWidget, reason: template.name);
      expect(
        find.descendant(of: tile(template.name), matching: find.text('PRO')),
        template.pro ? findsOneWidget : findsNothing,
        reason: template.name,
      );
    }
  });

  testWidgets('the sport filter shows only that sport', (tester) async {
    await openSeeAll(tester);
    // Names only: no counts on See all.
    expect(find.textContaining(RegExp(r'^Workout  \d')), findsNothing);
    final workout = find.descendant(
      of: find.byType(ChoiceChip),
      matching: find.text('Workout'),
    );
    // The row scrolls sideways; Workout is last.
    await tester.ensureVisible(workout);
    await tester.pumpAndSettle();
    await tester.tap(workout);
    await tester.pumpAndSettle();
    expect(tile('Gym Hour'), findsOneWidget);
    expect(tile('Studio Flow'), findsOneWidget);
    expect(tile('Sunrise Half'), findsNothing);
    final all = find.descendant(
      of: find.byType(ChoiceChip),
      matching: find.text('All'),
    );
    await tester.ensureVisible(all);
    await tester.pumpAndSettle();
    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(tile('Sunrise Half'), findsOneWidget);
  });

  testWidgets('with Pro, no badges', (tester) async {
    await openSeeAll(tester, pro: true);
    expect(
      find.descendant(
        of: find.byType(TemplatesScreen),
        matching: find.text('PRO'),
      ),
      findsNothing,
    );
  });

  testWidgets('a tile opens its preview', (tester) async {
    await openSeeAll(tester);
    await tester.tap(tile('Summit Day'));
    await tester.pumpAndSettle();
    expect(find.byType(TemplatePreviewScreen), findsOneWidget);
    expect(find.text('Summit Day'), findsWidgets);
  });
}
