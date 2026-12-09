import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/style_panels.dart';
import 'package:run4share/features/editor/surface.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../helpers/pump_app.dart';

void main() {
  /// The middle pixel (RGBA) of [child] painted in [look] over [wall].
  Future<List<int>> middle(
    WidgetTester tester,
    SurfaceLook look,
    Color wall,
    Color child,
  ) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Center(
        child: RepaintBoundary(
          key: key,
          child: ColoredBox(
            color: wall,
            child: onSurface(
              look,
              SizedBox.square(dimension: 60, child: ColoredBox(color: child)),
            ),
          ),
        ),
      ),
    );
    late ByteData data;
    await tester.runAsync(() async {
      final box =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      data = (await (await box.toImage()).toByteData())!;
    });
    return data.buffer.asUint8List((30 * 60 + 30) * 4, 4);
  }

  const white = Color(0xFFFFFFFF);
  const wall = Color(0xFFC8A078);

  testWidgets('paint darkens or lightens the wall, keeping its texture', (
    tester,
  ) async {
    final painted = await middle(tester, SurfaceLook.painted, wall, white);
    // Multiplied: every part of the wall's colour by the same amount.
    expect(painted[0], closeTo(0xC8 * 0.22, 2));
    expect(painted[1], closeTo(0xA0 * 0.22, 2));
    expect(painted[2], closeTo(0x78 * 0.22, 2));

    const road = Color(0xFF303438);
    final light = await middle(tester, SurfaceLook.light, road, white);
    expect(light[0], closeTo(255 - (255 - 0x30) * 0.24, 2));
  });

  testWidgets('shadows and dark text leave the wall bare', (tester) async {
    for (final dark in const [Color(0xFF000000), Color(0x59000000)]) {
      final bare = await middle(tester, SurfaceLook.painted, wall, dark);
      expect(bare.take(3), [0xC8, 0xA0, 0x78]);
    }
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('the panel fits a small phone in ${locale.languageCode}', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: baseOverrides(),
          child: MaterialApp(
            theme: AppTheme.dark,
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SurfacePanel(
                surface: const StickerSurface(tilt: -20, turn: -30),
                isPro: false,
                onLook: (_) {},
                onAngles: (_) {},
                onAnglesDone: () {},
                onClose: () {},
                background: 1,
                onBackground: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(SurfacePanel)).height,
        lessThan(400),
        reason: 'leaves room for the picture',
      );
    });
  }
}
