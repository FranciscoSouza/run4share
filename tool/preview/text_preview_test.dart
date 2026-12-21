// Renders the typing screen over a picture and every font as a text
// sticker. Not part of the suite:
// flutter test tool/preview/text_preview_test.dart
// PREVIEW_DIR (build/preview).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_theme.dart';
import 'package:run4share/features/text/own_text.dart';
import 'package:run4share/features/text/own_text_editor.dart';
import 'package:run4share/l10n/app_localizations.dart';

import '../../test/helpers/pump_app.dart';
import 'theme_preview_test.dart' show loadPreviewFonts;

/// The fonts of people's own text (Inter Bold and the five others).
Future<void> loadTextFonts() async {
  for (final (family, file) in [
    // Inter again with its bold: a second loader for a family adds to it.
    ('Inter', 'Inter-Bold'),
    ('PlayfairDisplay', 'PlayfairDisplay-BoldItalic'),
    ('Caveat', 'Caveat-Bold'),
    ('ArchivoBlack', 'ArchivoBlack-Regular'),
    ('DMMono', 'DMMono-Medium'),
    ('Pacifico', 'Pacifico-Regular'),
  ]) {
    final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
    await (FontLoader(family)
          ..addFont(Future.value(ByteData.sublistView(bytes))))
        .load();
  }
}

Future<void> _save(WidgetTester tester, GlobalKey key, String name) =>
    tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final out = Directory(
        Platform.environment['PREVIEW_DIR'] ?? 'build/preview',
      )..createSync(recursive: true);
      File('${out.path}/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });

/// Like pumpInApp, without waiting to settle: the cursor never stops
/// blinking.
Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view
    ..physicalSize = phoneSize * 2
    ..devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Material(child: child),
    ),
  );
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('render the typing screen', (tester) async {
    await tester.runAsync(() async {
      await loadPreviewFonts();
      await loadTextFonts();
    });
    // Decoded up front: file images never finish loading in a test.
    final picture = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(
        File('assets/templates/reformer-light.jpg').readAsBytesSync(),
      );
      return (await codec.getNextFrame()).image;
    });
    final key = GlobalKey();
    // The keyboard's room (an iPhone's, in pixels at 2x); drawn black.
    tester.view.viewInsets = const FakeViewPadding(bottom: 336 * 2);
    await _pump(
      tester,
      RepaintBoundary(
        key: key,
        child: OwnTextEditor(
          text: 'Core on fire\nSunday reset',
          look: const TextLook(font: TextFont.playfair, size: 130),
          scale: 390 / 1080,
          picture: picture,
        ),
      ),
    );
    await _save(tester, key, 'text-typing');
  });

  testWidgets('render every font', (tester) async {
    await tester.runAsync(() async {
      await loadPreviewFonts();
      await loadTextFonts();
    });
    final key = GlobalKey();
    await _pump(
      tester,
      RepaintBoundary(
        key: key,
        child: ColoredBox(
          color: const Color(0xFF5B6B7A),
          child: Center(
            child: FittedBox(
              child: Column(
                children: [
                  for (final (i, font) in TextFont.values.indexed)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: OwnTextView(
                        text: 'Core on fire',
                        look: TextLook(
                          font: font,
                          colour: textColours[i],
                          pill: i.isOdd,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await _save(tester, key, 'text-fonts');
  });
}
