import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/alignment_guides.dart';
import 'package:run4share/features/editor/story_canvas.dart';

import '../helpers/pump_app.dart';

void main() {
  const canvas = Size(360, 640);
  const half = Size(0.1, 0.05);

  group('snapPosition', () {
    test('snaps to the centre lines within 6 px', () {
      final snap = snapPosition(
        raw: const Offset(0.5 + 5 / 360, 0.5 - 4 / 640),
        half: half,
        others: const [],
        canvas: canvas,
      );
      expect(snap.center.dx, closeTo(0.5, 1e-9));
      expect(snap.center.dy, closeTo(0.5, 1e-9));
      expect(snap.vertical, const Guide(0.5, GuideKind.centre));
      expect(snap.horizontal, const Guide(0.5, GuideKind.centre));
    });

    test('does not snap further than 6 px away', () {
      final snap = snapPosition(
        raw: const Offset(0.5 + 8 / 360, 0.3),
        half: half,
        others: const [],
        canvas: canvas,
      );
      expect(snap.any, isFalse);
      expect(snap.center.dx, closeTo(0.5 + 8 / 360, 1e-9));
    });

    test('holds the line until dragged 18 px away', () {
      final first = snapPosition(
        raw: const Offset(0.5 + 3 / 360, 0.3),
        half: half,
        others: const [],
        canvas: canvas,
      );
      expect(first.vertical?.kind, GuideKind.centre);
      final held = snapPosition(
        raw: const Offset(0.5 + 15 / 360, 0.3),
        half: half,
        others: const [],
        canvas: canvas,
        previous: first,
      );
      expect(held.vertical?.kind, GuideKind.centre);
      expect(held.center.dx, closeTo(0.5, 1e-9));
      final free = snapPosition(
        raw: const Offset(0.5 + 20 / 360, 0.3),
        half: half,
        others: const [],
        canvas: canvas,
        previous: held,
      );
      expect(free.vertical, isNull);
    });

    test('an edge snaps to the safe margin', () {
      // Left edge 4 px right of the 6 % margin.
      final left = safeMargins.left + 4 / 360;
      final snap = snapPosition(
        raw: Offset(left + half.width, 0.3),
        half: half,
        others: const [],
        canvas: canvas,
      );
      expect(snap.vertical, Guide(safeMargins.left, GuideKind.margin));
      expect(snap.center.dx - half.width, closeTo(safeMargins.left, 1e-9));
    });

    test("lines up with another sticker's edge", () {
      const other = Rect.fromLTRB(0.2, 0.7, 0.45, 0.8);
      final snap = snapPosition(
        raw: Offset(0.2 + half.width + 3 / 360, 0.3),
        half: half,
        others: const [other],
        canvas: canvas,
      );
      expect(snap.vertical, const Guide(0.2, GuideKind.item));
      expect(snap.center.dx - half.width, closeTo(0.2, 1e-9));
    });
  });

  test('a turned box is wider', () {
    final straight = rotatedHalf(200, 100, 0);
    expect(straight, const Size(100, 50));
    final quarter = rotatedHalf(200, 100, math.pi / 2);
    expect(quarter.width, closeTo(50, 1e-9));
    expect(quarter.height, closeTo(100, 1e-9));
  });

  testWidgets('dragging onto the centre shows a line and taps once', (
    tester,
  ) async {
    final haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    var placement = const StickerPlacement(center: Offset(0.3, 0.3));
    await tester.pumpInApp(
      Center(
        child: SizedBox(
          width: 360,
          child: StatefulBuilder(
            builder: (context, setState) => StoryCanvas(
              format: ShareFormat.story,
              background: const ColoredBox(color: Colors.blueGrey),
              watermark: false,
              editable: true,
              extras: [
                CanvasItem(
                  id: 'box',
                  child: const SizedBox(
                    width: 200,
                    height: 100,
                    child: ColoredBox(color: Colors.white),
                  ),
                  placement: placement,
                ),
              ],
              onPlacement: (_, p) => setState(() => placement = p),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    Finder guides() => find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is GuidePainter,
        );
    expect(guides(), findsNothing);

    final canvasBox = tester.getRect(find.byType(StoryCanvas));
    final start = canvasBox.topLeft +
        Offset(canvasBox.width * 0.3, canvasBox.height * 0.3);
    final gesture = await tester.startGesture(start);
    // Sweep right in 2 px steps until the sticker's centre sits on the
    // centre line.
    var finger = start;
    var onCentre = false;
    for (var i = 0; i < 150 && !onCentre; i++) {
      finger += const Offset(2, 0);
      await gesture.moveTo(finger);
      await tester.pump();
      onCentre = (placement.center.dx - 0.5).abs() < 1e-9;
    }
    expect(onCentre, isTrue, reason: 'the centre snaps');
    expect(guides(), findsOneWidget);
    expect(haptics, isNotEmpty);
    final taps = haptics.length;

    // A little further: it stays on the line, without another tap.
    finger += const Offset(4, 0);
    await gesture.moveTo(finger);
    await tester.pump();
    expect(placement.center.dx, closeTo(0.5, 1e-9));
    expect(haptics, hasLength(taps), reason: 'one tap on landing');

    await gesture.up();
    await tester.pump();
    expect(guides(), findsNothing, reason: 'lines go when let go');
  });

  testWidgets('turning onto straight taps once', (tester) async {
    final haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    var placement = const StickerPlacement(
      center: Offset(0.5, 0.5),
      rotation: 0.3,
    );
    await tester.pumpInApp(
      Center(
        child: SizedBox(
          width: 360,
          child: StatefulBuilder(
            builder: (context, setState) => StoryCanvas(
              format: ShareFormat.story,
              background: const ColoredBox(color: Colors.blueGrey),
              watermark: false,
              editable: true,
              selected: 'box',
              extras: [
                CanvasItem(
                  id: 'box',
                  child: const SizedBox(
                    width: 200,
                    height: 100,
                    child: ColoredBox(color: Colors.white),
                  ),
                  placement: placement,
                ),
              ],
              onPlacement: (_, p) => setState(() => placement = p),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final centre = tester.getRect(find.byType(StoryCanvas)).center;
    final handle = tester.getCenter(find.byIcon(AppIcons.refresh));
    final arm = handle - centre;
    final gesture = await tester.startGesture(handle);
    // Turn back in 0.01 rad steps, past straight.
    var landedAt = -1;
    for (var i = 1; i <= 40; i++) {
      final a = arm.direction - i * 0.01;
      await gesture.moveTo(centre + Offset.fromDirection(a, arm.distance));
      await tester.pump();
      if (landedAt < 0 && placement.rotation == 0) landedAt = haptics.length;
    }
    await gesture.up();
    expect(landedAt, 1, reason: 'one tap on becoming straight');
    expect(haptics, hasLength(1), reason: 'no tap while it stays straight');
  });
}
