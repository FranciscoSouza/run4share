// Renders every video template at a few moments to one PNG, for a visual
// check. Not part of the suite:
// flutter test tool/preview/video_preview_test.dart
// PREVIEW_LANG (en), PREVIEW_UNITS (km or mi), PREVIEW_LONG=1 for long
// figures, PREVIEW_FIGURES=0 for the scenes alone,
// PREVIEW_ONLY=id,id for some, PREVIEW_DIR (build/preview).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/app_localizations.dart';

import 'theme_preview_test.dart' show loadPreviewFonts;

void main() {
  testWidgets('render the video templates', (tester) async {
    await tester.runAsync(() async {
      await loadPreviewFonts();
      await initializeDateFormatting();
      final env = Platform.environment;
      final lang = env['PREVIEW_LANG'] ?? 'en';
      final out = Directory(env['PREVIEW_DIR'] ?? 'build/preview')
        ..createSync(recursive: true);
      final format = ActivityFormat(
        l10n: lookupAppLocalizations(Locale(lang)),
        locale: lang,
        units: env['PREVIEW_UNITS'] == 'mi' ? Units.mi : Units.km,
      );
      const size = Size(225, 400);
      const moments = [0.9, 2.3, 3.4, 5.4];
      const perRow = 8;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final only = env['PREVIEW_ONLY']?.split(',');
      final shown = [
        for (final t in videoTemplates)
          if (only == null || only.contains(t.id)) t,
      ];
      for (final (x, template) in shown.indexed) {
        var activity = sampleActivityFor(template.sport, name: 'Sample');
        if (env['PREVIEW_LONG'] == '1') {
          activity = activity.copyWith(
            distance: const Value(188880),
            movingTime: 45296,
            averageSpeed: const Value(1.9),
            calories: const Value(12480),
            elevationGain: const Value(12480),
          );
        }
        final stats = SceneStats.of(activity, format);
        for (final (y, t) in moments.indexed) {
          canvas
            ..save()
            ..translate(
              x % perRow * (size.width + 6),
              (x ~/ perRow * moments.length + y) * (size.height + 6),
            );
          paintVideoTemplate(
            canvas,
            size,
            template,
            t,
            stats,
            watermark: true,
            figures: env['PREVIEW_FIGURES'] != '0',
          );
          canvas.restore();
        }
      }
      final image = await recorder.endRecording().toImage(
            (perRow * (size.width + 6)).round(),
            ((shown.length / perRow).ceil() *
                    moments.length *
                    (size.height + 6))
                .round(),
          );
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${out.path}/videos-$lang.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
