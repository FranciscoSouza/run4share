// Renders the calories-as-food sticker for each food to one PNG, for a
// visual check (phase 25). Not part of the suite:
// flutter test tool/preview/food_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/stickers/data_sticker_views.dart';
import 'package:run4share/features/stickers/food.dart';
import 'package:run4share/l10n/app_localizations.dart';

import 'theme_preview_test.dart' show loadPreviewFonts;

void main() {
  testWidgets('render the foods', (tester) async {
    await tester.runAsync(loadPreviewFonts);
    final lang = Platform.environment['PREVIEW_LANG'] ?? 'en';
    final out =
        Directory(Platform.environment['PREVIEW_DIR'] ?? 'build/preview')
          ..createSync(recursive: true);
    tester.view
      ..physicalSize = const Size(1080, 2000)
      ..devicePixelRatio = 1;
    final key = GlobalKey();
    await tester.pumpWidget(
      Localizations(
        locale: Locale(lang),
        delegates: AppLocalizations.localizationsDelegates,
        child: RepaintBoundary(
          key: key,
          child: ColoredBox(
            color: const Color(0xFF7A5A6B),
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (food, kcal) in [
                    (Food.banana, 50.0),
                    (Food.burger, 743.0),
                    (Food.milkshake, 343.0),
                    (Food.soda, 1470.0),
                    (Food.latte, 380.0),
                    (Food.cupcake, 600.0),
                    (Food.pizza, 1140.0),
                    (Food.doughnut, 625.0),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 30),
                      child: FoodSticker(
                        kcal: kcal,
                        food: food,
                        colour: const Color(0xFFFFFFFF),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 0.5);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${out.path}/foods-$lang.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
