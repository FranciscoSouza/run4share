import 'dart:async';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/stickers/data_sticker_views.dart';
import 'package:run4share/features/stickers/extra_sticker_view.dart';
import 'package:run4share/features/stickers/polyline.dart';
import 'package:run4share/features/templates/template_samples.dart';

import '../helpers/pump_app.dart';
import '../photos/fake_photo_library.dart';
import '../photos/strava_photos_test.dart' show withPhotos;

double metresBetween((double, double) a, (double, double) b) {
  final x =
      (b.$2 - a.$2) * 111195 * math.cos((a.$1 + b.$1) / 2 * math.pi / 180);
  final y = (b.$1 - a.$1) * 111195;
  return math.sqrt(x * x + y * y);
}

void main() {
  final loop = decodePolyline(
    sampleActivityFor(SportKind.run, name: '').polyline!,
  );
  const home = (38.72, -9.14);
  (double, double) at(double north, double east) => (
        home.$1 + north / 111195,
        home.$2 + east / (111195 * math.cos(home.$1 * math.pi / 180)),
      );

  double length(List<(double, double)> line) => routeMetres(line).last;

  test('each end loses its share of the line, whatever the size of the map',
      () {
    // The same shape, 1 to 20 times the size.
    List<(double, double)> scaled(double by) => [
          for (final p in loop)
            (
              loop.first.$1 + (p.$1 - loop.first.$1) * by,
              loop.first.$2 + (p.$2 - loop.first.$2) * by,
            ),
        ];
    for (final cut in RouteCut.values) {
      for (var angle = 0.0; angle < 6.3; angle += 0.9) {
        final privacy = RoutePrivacy(hide: true, cut: cut, angle: angle);
        for (final by in [1.0, 5.0, 20.0]) {
          final whole = scaled(by);
          final left = visibleRoute(whole, privacy);
          // Both ends together: 2.3 shares of it.
          expect(
            1 - length(left) / length(whole),
            closeTo(cut.share * 2.3, 0.01),
          );
          expect(left.first, isNot(whole.first));
          expect(left.last, isNot(whole.last));
        }
      }
    }
  });

  test('off: the route is drawn as it is', () {
    expect(visibleRoute(loop, const RoutePrivacy()), loop);
  });

  test('back and forth on one road: only the ends go', () {
    // 1 km up and down five times, which the old circles wiped out.
    final route = [
      for (var i = 0; i < 5; i++) ...[home, at(1000, 0)],
      home,
    ];
    final left = visibleRoute(
      route,
      const RoutePrivacy(hide: true, cut: RouteCut.large),
    );
    expect(length(left), closeTo(7700, 20));
    // Every turn in between is still there.
    expect(left.length, 2 + 7);
  });

  test('a short walk loses at least 100 m at each end; a tiny one all', () {
    const privacy = RoutePrivacy(hide: true, cut: RouteCut.small);
    final left = visibleRoute([home, at(1000, 0)], privacy);
    expect(metresBetween(left.first, home), greaterThanOrEqualTo(99));
    expect(metresBetween(left.last, at(1000, 0)), greaterThanOrEqualTo(99));
    expect(visibleRoute([home, at(100, 0), at(0, 100)], privacy), isEmpty);
    expect(visibleRoute([home, home, home], privacy), isEmpty);
    expect(visibleRoute([home], privacy), isEmpty);
    final activity = sampleActivityFor(SportKind.run, name: '').copyWith(
      polyline: Value(encodePolyline([home, at(100, 0), at(0, 100)])),
    );
    final facts = StickerFacts(activity: activity, routePrivacy: privacy);
    expect(facts.hasRoute, isFalse);
    expect(facts.routeTooShort, isTrue);
  });

  test('saved and read back; rubbish counts as never asked', () {
    const choice = RoutePrivacy(
      hide: true,
      cut: RouteCut.small,
      asked: true,
      angle: 2,
    );
    expect(RoutePrivacy.parse(choice.toJson()), choice);
    expect(RoutePrivacy.parse(null), const RoutePrivacy());
    expect(RoutePrivacy.parse('{"cut":"huge"}').cut, RouteCut.medium);
    // From a test version.
    expect(RoutePrivacy.parse('{"metres":1000}').cut, RouteCut.large);
    expect(RoutePrivacy.parse('nope').asked, isFalse);
  });

  testWidgets('asked the first time a route is used, then never again', (
    tester,
  ) async {
    final db = testDatabase();
    late int id;
    await tester.runAsync(() async {
      final repo = ActivityRepository(db);
      await repo.upsertStrava(withPhotos(1));
      id = (await repo.watchAll().first).single.id;
    });
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(db: db, routePrivacy: const RoutePrivacy()),
        photoLibraryProvider.overrideWithValue(FakePhotoLibrary()),
      ],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    final router = container.read(routerProvider);
    final path = AppRoutes.routeBackground(id);
    RouteSticker route() => tester.widget(find.byType(RouteSticker).first);

    unawaited(router.push(path));
    await tester.pumpAndSettle();
    expect(find.text('Your route can show where you live'), findsOneWidget);
    // Back leaves the question open: Next asks again.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(container.read(routePrivacyProvider).asked, isFalse);
    await tester.tap(find.text('Photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide start and end'));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(container.read(routePrivacyProvider).hide, isTrue);
    expect(route().privacy.hide, isTrue, reason: 'in the editor');
  });
}
