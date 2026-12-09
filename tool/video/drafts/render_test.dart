// Renders the draft video templates. Not part of the suite:
// flutter test tool/video/drafts/render_test.dart
// Writes sheet PNGs (one per sport) and, with FRAMES=1, raw frames for
// tool/video/drafts/encode.swift (one at a time: FRAMES needs ONLY). OUT
// is the folder, ONLY one id (a draft or a template in the app),
// PREVIEW_LANG, PREVIEW_UNITS and PREVIEW_LONG as in video_preview_test.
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

import '../../preview/theme_preview_test.dart' show loadPreviewFonts;
import 'drafts.dart';

void main() {
  testWidgets('render the drafts',
      timeout: const Timeout(Duration(minutes: 20)), (tester) async {
    await tester.runAsync(() async {
      await loadPreviewFonts();
      await initializeDateFormatting();
      final env = Platform.environment;
      final lang = env['PREVIEW_LANG'] ?? 'en';
      final out = Directory(env['OUT'] ?? 'build/preview/drafts')
        ..createSync(recursive: true);
      final format = ActivityFormat(
        l10n: lookupAppLocalizations(Locale(lang)),
        locale: lang,
        units: env['PREVIEW_UNITS'] == 'mi' ? Units.mi : Units.km,
      );
      SceneStats statsFor(VideoTemplate template) {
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
        return SceneStats.of(activity, format);
      }

      final only = env['ONLY'];
      final templates = only == null
          ? draftVideoTemplates
          : [...draftVideoTemplates, ...videoTemplates]
              .where((t) => t.id == only);
      if (env['FRAMES'] == '1') {
        const size = Size(540, 960);
        for (final template in templates) {
          final file = File('${out.path}/frames.rgba').openSync(
            mode: FileMode.write,
          );
          final stats = statsFor(template);
          for (var i = 0; i < 180; i++) {
            final recorder = ui.PictureRecorder();
            paintVideoTemplate(
              Canvas(recorder),
              size,
              template,
              i / 30,
              stats,
              watermark: true,
            );
            final picture = recorder.endRecording();
            final image = await picture.toImage(540, 960);
            final bytes = await image.toByteData();
            file.writeFromSync(bytes!.buffer.asUint8List());
            picture.dispose();
            image.dispose();
          }
          file.closeSync();
        }
        return;
      }
      const size = Size(252, 448);
      final moments = [
        // Four, e.g. MOMENTS=0.8,1.0,1.2,1.4
        for (final m in (env['MOMENTS'] ?? '0.6,1.5,2.4,5.2').split(','))
          double.parse(m),
      ];
      for (final sport in SportKind.values) {
        final list = templates.where((t) => t.sport == sport).toList();
        if (list.isEmpty) continue;
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        for (final (y, template) in list.indexed) {
          for (final (x, t) in moments.indexed) {
            canvas
              ..save()
              ..translate(
                (x + (y.isOdd ? 4 : 0)) * (size.width + 6),
                (y ~/ 2) * (size.height + 6),
              );
            paintVideoTemplate(
              canvas,
              size,
              template,
              t,
              statsFor(template),
              watermark: true,
            );
            canvas.restore();
          }
        }
        final image = await recorder.endRecording().toImage(
              (8 * (size.width + 6)).round(),
              (((list.length + 1) ~/ 2) * (size.height + 6)).round(),
            );
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('${out.path}/${sport.name}-$lang.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      }
    });
  });
}
