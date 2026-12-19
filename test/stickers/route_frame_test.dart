import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/stickers/data_sticker_views.dart';
import 'package:run4share/features/strava/strava_demo.dart';
import 'package:run4share/features/templates/template_info.dart';

/// Route frames and backings (phase 39).
void main() {
  const base = CreationDraft(
    activityId: 1,
    photoId: 'p',
    format: ShareFormat.story,
    crop: Rect.fromLTWH(0, 0, 1, 1),
    themeId: 'inline-top',
    sticker: StickerPlacement(center: Offset(0.5, 0.5)),
  );
  const route = ExtraSticker(
    id: 1,
    kind: ExtraKind.route,
    value: 'neon',
    placement: StickerPlacement(center: Offset(0.5, 0.4)),
  );

  group('ExtraSticker', () {
    test('frame and backing survive JSON', () {
      final framed = route.copyWith(frame: RouteFrame.circle, backing: -0.4);
      final back = ExtraSticker.fromJson(framed.toJson())!;
      expect(back.frame, RouteFrame.circle);
      expect(back.backing, closeTo(-0.4, 1e-9));
    });

    test('drafts saved before frames still load, unframed', () {
      final old = route.toJson()
        ..remove('frame')
        ..remove('backing');
      final back = ExtraSticker.fromJson(old)!;
      expect(back.frame, RouteFrame.none);
      expect(back.backing, 0);
      // And nothing new is written for an unframed route.
      expect(route.toJson().containsKey('frame'), isFalse);
      expect(route.toJson().containsKey('backing'), isFalse);
    });

    test('an unknown frame or a wild backing is made safe', () {
      final back = ExtraSticker.fromJson({
        ...route.toJson(),
        'frame': 'hexagon',
        'backing': 7,
      })!;
      expect(back.frame, RouteFrame.none);
      expect(back.backing, 1);
    });

    test('only a route can be framed', () {
      expect(route.framed, isFalse);
      expect(route.copyWith(frame: RouteFrame.square).framed, isTrue);
      const label = ExtraSticker(
        id: 2,
        kind: ExtraKind.label,
        value: 'record',
        placement: StickerPlacement(center: Offset(0.5, 0.5)),
        frame: RouteFrame.circle,
      );
      expect(label.framed, isFalse);
    });
  });

  test('a framed route is Pro; colour and a plain neon route are not', () {
    expect(
      draftNeedsPro(
        base.copyWith(
          extras: [route.copyWith(colour: StickerColour.amber)],
        ),
      ),
      isFalse,
    );
    for (final frame in [
      RouteFrame.square,
      RouteFrame.rounded,
      RouteFrame.circle,
    ]) {
      expect(
        draftNeedsPro(base.copyWith(extras: [route.copyWith(frame: frame)])),
        isTrue,
        reason: frame.name,
      );
    }
  });

  test('backing colours: white below 0, black above, clear at 0', () {
    expect(routeBackingColour(0).a, 0);
    expect(routeBackingColour(-1), const Color(0xFFFFFFFF));
    expect(routeBackingColour(1), const Color(0xFF0D0C0A));
    expect(routeBackingColour(-0.5).a, closeTo(0.5, 0.01));
  });

  group('RouteSticker', () {
    Future<Size> sizeOf(WidgetTester tester, RouteFrame frame) async {
      await tester.pumpWidget(
        // Its own size, as on the canvas: the test's window is shorter.
        UnconstrainedBox(
          clipBehavior: Clip.hardEdge,
          child: RouteSticker(
            polyline: demoRoute(1, 10050),
            style: RouteStyle.neon,
            colour: const Color(0xFFFFFFFF),
            frame: frame,
            backing: -0.35,
          ),
        ),
      );
      return tester.getSize(find.byType(RouteSticker));
    }

    testWidgets('every frame is square and holds the whole route', (
      tester,
    ) async {
      final plain = await sizeOf(tester, RouteFrame.none);
      for (final frame in [
        RouteFrame.square,
        RouteFrame.rounded,
        RouteFrame.circle,
      ]) {
        final framed = await sizeOf(tester, frame);
        expect(framed.width, framed.height, reason: frame.name);
        expect(framed.width, greaterThanOrEqualTo(plain.longestSide));
        expect(tester.takeException(), isNull);
      }
      // The circle reaches the route's corners, so it's the biggest.
      final square = await sizeOf(tester, RouteFrame.square);
      final circle = await sizeOf(tester, RouteFrame.circle);
      expect(circle.width, greaterThanOrEqualTo(square.width));
    });
  });
}
