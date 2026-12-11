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

/// How near the drawn line comes to [place], also between its points.
double nearest(List<List<(double, double)>> parts, (double, double) place) {
  var best = double.infinity;
  for (final part in parts) {
    for (var i = 1; i < part.length; i++) {
      for (var k = 0; k <= 50; k++) {
        final t = k / 50;
        best = math.min(
          best,
          metresBetween(
            (
              part[i - 1].$1 + (part[i].$1 - part[i - 1].$1) * t,
              part[i - 1].$2 + (part[i].$2 - part[i - 1].$2) * t,
            ),
            place,
          ),
        );
      }
    }
  }
  return best;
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

  test('nothing within the distance of either end is left, at any angle', () {
    for (final metres in routeHideChoices) {
      for (var angle = 0.0; angle < 6.3; angle += 0.5) {
        final parts = visibleRoute(
          loop,
          RoutePrivacy(hide: true, metres: metres, angle: angle),
        );
        expect(parts, isNotEmpty);
        expect(nearest(parts, loop.first), greaterThanOrEqualTo(metres - 1));
        expect(nearest(parts, loop.last), greaterThanOrEqualTo(metres - 1));
      }
    }
  });

  test('off: the route is drawn as it is', () {
    expect(visibleRoute(loop, const RoutePrivacy()), [loop]);
  });

  test('passing home again is hidden too, even between two far points', () {
    // Out east, then one straight line right past home, then north.
    final route = [home, at(0, 3000), at(50, -3000), at(3000, -3000)];
    final parts = visibleRoute(route, const RoutePrivacy(hide: true));
    expect(parts.length, 2);
    expect(nearest(parts, home), greaterThanOrEqualTo(499));
  });

  test('a short route, or one that never leaves, leaves nothing', () {
    const privacy = RoutePrivacy(hide: true);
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
    const choice = RoutePrivacy(hide: true, metres: 200, asked: true, angle: 2);
    expect(RoutePrivacy.parse(choice.toJson()), choice);
    expect(RoutePrivacy.parse(null), const RoutePrivacy());
    expect(RoutePrivacy.parse('{"metres":7}').metres, 500);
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
