import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/create/route_background_screen.dart';
import 'package:run4share/features/editor/editor_screen.dart';
import 'package:run4share/features/home/strava_photo_strip.dart';
import 'package:run4share/features/photos/backgrounds.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/strava/strava_api.dart';
import 'package:run4share/features/strava/strava_session_store.dart';

import '../activities/fake_strava_api.dart';
import '../helpers/pump_app.dart';
import '../strava/fakes.dart';
import 'fake_photo_library.dart';
import 'strava_photos_test.dart' show withPhotos;

void main() {
  test('a background is a 9:16 gradient PNG', () async {
    final library = WithBackgrounds(FakePhotoLibrary());
    final bytes = await library.preview('background:ocean', maxSide: 1920);
    final codec = await ui.instantiateImageCodec(bytes!);
    final image = (await codec.getNextFrame()).image;
    expect((image.width, image.height), (1080, 1920));
    // Other IDs go to the wrapped library.
    expect(
      await library.preview('photo:test-1', maxSide: 100),
      testPhoto,
    );
    expect(backgroundById('background:nope'), isNull);
  });

  testWidgets(
      'the route sits first in the photo row; tapping it chooses a '
      'background and opens the editor with the route', (tester) async {
    final db = testDatabase();
    final api = FakeStravaApi(withPhotos(1));
    late int id;
    await tester.runAsync(() async {
      final repo = ActivityRepository(db);
      await repo.upsertStrava(withPhotos(1));
      final run = (await repo.watchAll().first).single;
      id = run.id;
      await repo.setPhotos(
        run.id,
        await api.photos(1, size: 600),
        count: 2,
      );
    });
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(
          db: db,
          store: MemoryStravaSessionStore(session()),
        ),
        stravaApiProvider.overrideWithValue(api),
        clockProvider.overrideWithValue(() => testNow),
        photoLibraryProvider.overrideWithValue(FakePhotoLibrary()),
      ],
    );
    await tester.pumpAndSettle();
    await tester.showOnHome(find.byType(StravaPhotoStrip));
    final route = find.bySemanticsLabel('Route: put it on a background');
    expect(route, findsOneWidget);
    expect(find.bySemanticsLabel('Strava photo 1'), findsOneWidget);
    expect(
      tester.getTopLeft(route).dx,
      lessThan(tester.getTopLeft(find.bySemanticsLabel('Strava photo 1')).dx),
      reason: 'the route comes first',
    );

    await tester.tap(route);
    await tester.pumpAndSettle();
    expect(find.byType(RouteBackgroundScreen), findsOneWidget);
    expect(find.text('Choose a background'), findsOneWidget);
    // As a video first; this is the photo.
    await tester.tap(find.text('Photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Background 2'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next'));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(EditorScreen), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(EditorScreen)),
    );
    final draft = container.read(creationDraftProvider)!;
    expect(draft.activityId, id);
    expect(draft.photoId, 'background:ocean');
    expect(draft.format, ShareFormat.story);
    expect(draft.extras.single.kind, ExtraKind.route);
    expect(draft.extras.single.value, 'neon');
    expect(draft.extras.single.id, 1);
  });

  testWidgets('a route without photos still gets the row; no route, none', (
    tester,
  ) async {
    final db = testDatabase();
    await tester.runAsync(() async {
      final repo = ActivityRepository(db);
      // A Strava run with a route and no photos.
      await repo.upsertStrava(runs(1));
      await repo.saveManual(
        name: 'Leg Day',
        sportType: 'Workout',
        startLocal: DateTime.utc(2026, 11, 13, 7),
        movingTime: 1800,
      );
    });
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(
          db: db,
          store: MemoryStravaSessionStore(session()),
        ),
        stravaApiProvider.overrideWithValue(FakeStravaApi(runs(1))),
        clockProvider.overrideWithValue(() => testNow),
      ],
    );
    await tester.pumpAndSettle();
    await tester.showOnHome(find.text('Leg Day'));
    expect(
      find.bySemanticsLabel('Route: put it on a background'),
      findsOneWidget,
    );
    expect(find.byType(StravaPhotoStrip), findsOneWidget, reason: 'Run 1');
  });
}
