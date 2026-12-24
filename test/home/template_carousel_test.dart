import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/home/featured_templates.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/pro/pro_screen.dart';
import 'package:run4share/features/templates/template_activity_screen.dart';
import 'package:run4share/features/templates/template_cards.dart';
import 'package:run4share/features/templates/template_preview_screen.dart';
import 'package:run4share/features/video/video_preview_screen.dart';
import 'package:run4share/features/video/video_template_view.dart';

import '../helpers/pump_app.dart';

void main() {
  Future<void> launch(WidgetTester tester, {bool pro = false}) async {
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(),
        proAtLaunchProvider.overrideWithValue(pro),
      ],
    );
    await tester.pumpAndSettle();
  }

  Finder carousel() => find.descendant(
        of: find.byType(FeaturedTemplates),
        matching: find.byType(PageView),
      );

  /// The centred card, by what a screen reader says: phones don't show the
  /// name.
  void showing(WidgetTester tester, String name, String what) {
    final x = tester.getCenter(carousel()).dx;
    final card = find.bySemanticsLabel('$name, $what').evaluate().where((e) {
      final box = e.renderObject! as RenderBox;
      final at = box.localToGlobal(box.size.center(Offset.zero)).dx;
      return (at - x).abs() < 2;
    });
    expect(card, hasLength(1));
    expect(find.text(name), findsNothing);
  }

  /// One card's width to the left, at finger speed: the next template.
  Future<void> swipe(WidgetTester tester) async {
    await tester.timedDrag(
      carousel(),
      const Offset(-145, 0),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
  }

  /// The next card peeks at the right edge (scaled to 0.82): tap there.
  Future<void> tapNext(WidgetTester tester) async {
    final view = tester.getRect(carousel());
    await tester.tapAt(Offset(view.right - 20, view.center.dy));
    await tester.pumpAndSettle();
  }

  testWidgets('featured templates in order; swiping follows', (tester) async {
    await launch(tester);
    for (final (name, what) in const [
      ('Above the Clouds', 'Run · Video'),
      ('Sunrise Half', 'Run · Pace'),
      ('Fetch', 'Walk · Video'),
      ('Gym Hour', 'Workout · Calories as food'),
      ('Good Dog', 'Walk'),
      ('Open Road', 'Ride · Video · Pro'),
      ('Summit Day', 'Hike · Elevation · Pro'),
      ('Mountain Climb', 'Ride · Route · Pro'),
      ('Lift Off', 'Workout · Video'),
      ('Studio Flow', 'Workout · Heart rate · Pro'),
      ('Night Run', 'Run · Heart rate · Pro'),
      ('Road to the Summit', 'Hike · Video · Pro'),
    ]) {
      showing(tester, name, what);
      await swipe(tester);
    }
  });

  test('every featured template, and videos never side by side', () {
    expect(
      featuredCards.whereType<FeaturedPhoto>().map((c) => c.template),
      featuredTemplates,
    );
    final videos = featuredCards.whereType<FeaturedVideo>().toList();
    expect(videos, hasLength(featuredVideos.length));
    expect(videos.map((c) => c.template.sport).toSet(), hasLength(5));
    for (final (i, card) in featuredCards.indexed) {
      final next = featuredCards[(i + 1) % featuredCards.length];
      expect(card is FeaturedVideo && next is FeaturedVideo, isFalse);
    }
  });

  testWidgets('a video card opens the video template', (tester) async {
    await launch(tester);
    await tester.tap(
      find.bySemanticsLabel(RegExp('^Above the Clouds, ')).first,
    );
    await tester.pumpAndSettle();
    expect(find.byType(VideoPreviewScreen), findsOneWidget);
  });

  testWidgets('only the centred video plays', (tester) async {
    // Not settled: that would wait until the carousel moves on to a photo.
    await tester.pumpApp(
      overrides: baseOverrides(scenesMove: true),
      settle: false,
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    Iterable<bool> playing() => tester
        .widgetList<VideoTemplateView>(find.byType(VideoTemplateView))
        .map((v) => v.playing);
    expect(playing().where((p) => p), hasLength(1));
    expect(tester.hasRunningAnimations, isTrue);
    // Three cards on, no video is in the centre.
    for (var i = 0; i < 3; i++) {
      await tester.timedDrag(
        carousel(),
        const Offset(-145, 0),
        const Duration(milliseconds: 400),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }
    expect(playing().where((p) => p), isEmpty);
  });

  testWidgets('with Pro the what line drops "Pro"', (tester) async {
    await launch(tester, pro: true);
    for (var i = 0; i < 6; i++) {
      await swipe(tester);
    }
    showing(tester, 'Summit Day', 'Hike · Elevation');
  });

  testWidgets('a side card comes to the centre; the centre opens', (
    tester,
  ) async {
    await launch(tester);
    await tapNext(tester);
    showing(tester, 'Sunrise Half', 'Run · Pace');
    expect(find.byType(TemplatePreviewScreen), findsNothing);

    await tester.tap(find.bySemanticsLabel(RegExp('^Sunrise Half, ')).first);
    await tester.pumpAndSettle();
    expect(find.byType(TemplatePreviewScreen), findsOneWidget);
  });

  testWidgets('no button on Home: the centre card leads to the template', (
    tester,
  ) async {
    await launch(tester);
    expect(
      find.descendant(
        of: find.byType(FeaturedTemplates),
        matching: find.text('Use this template'),
      ),
      findsNothing,
    );
    await swipe(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Sunrise Half, ')).first);
    await tester.pumpAndSettle();
    expect(find.byType(TemplatePreviewScreen), findsOneWidget);
    // Which picture: the template's, or one from the gallery.
    await tester.tap(find.text('Use this template'));
    await tester.pumpAndSettle();
    expect(find.text('Which picture?'), findsOneWidget);
    await tester.tap(find.text("Use the template's picture"));
    await tester.pumpAndSettle();
    expect(find.byType(TemplateActivityScreen), findsOneWidget);
  });

  testWidgets('a Pro template without Pro: the preview leads to Pro', (
    tester,
  ) async {
    await launch(tester);
    for (var i = 0; i < 6; i++) {
      await swipe(tester);
    }
    await tester.tap(find.bySemanticsLabel(RegExp('^Summit Day, ')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use this template'));
    await tester.pumpAndSettle();
    expect(find.byType(ProScreen), findsOneWidget);
  });

  testWidgets('advances by itself: 7 s on a video, 5 s on a photo', (
    tester,
  ) async {
    await launch(tester);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    showing(tester, 'Above the Clouds', 'Run · Video');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    showing(tester, 'Sunrise Half', 'Run · Pace');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    showing(tester, 'Fetch', 'Walk · Video');
  });

  testWidgets('a touch pauses it for 10 s', (tester) async {
    await launch(tester);
    // A small drag that springs back: touched, no page change.
    await tester.drag(carousel(), const Offset(20, 0));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    showing(tester, 'Above the Clouds', 'Run · Video');
    // The 10 quiet seconds end, then the video's own 7.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    showing(tester, 'Sunrise Half', 'Run · Pace');
  });

  for (final (name, features) in const [
    ('animations off', FakeAccessibilityFeatures(disableAnimations: true)),
    ('a screen reader', FakeAccessibilityFeatures(accessibleNavigation: true)),
  ]) {
    testWidgets('no auto-advance with $name', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = features;
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await launch(tester);
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
      showing(tester, 'Above the Clouds', 'Run · Video');
    });
  }

  testWidgets('See all opens the grid', (tester) async {
    await launch(tester);
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    expect(find.text('Templates'), findsOneWidget);
    // The container is still alive for the next test's pumps.
    expect(
      ProviderScope.containerOf(tester.element(find.text('Templates'))),
      isNotNull,
    );
  });
}
