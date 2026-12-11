// Renders the map video in its looks to one PNG, for a visual check. Not
// part of the suite:
// flutter test tool/preview/map_preview_test.dart
// PREVIEW_LANG (en), PREVIEW_UNITS (km or mi), PREVIEW_SPORT (run, ride...),
// PREVIEW_LONG=1 for a marathon with a long name, PREVIEW_HIDE=1 for hidden
// ends, PREVIEW_ALL=1 for every figure, PREVIEW_DIR (build/preview).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/map_video/map_scene.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/strava/strava_models.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/l10n/app_localizations.dart';

import 'theme_preview_test.dart' show loadPreviewFonts;

void main() {
  testWidgets('render the map video', (tester) async {
    await tester.runAsync(() async {
      await loadPreviewFonts();
      await initializeDateFormatting();
      final env = Platform.environment;
      final lang = env['PREVIEW_LANG'] ?? 'en';
      final out = Directory(env['PREVIEW_DIR'] ?? 'build/preview')
        ..createSync(recursive: true);
      final sport = SportKind.values.byName(env['PREVIEW_SPORT'] ?? 'run');
      var activity = sampleActivityFor(sport, name: 'Morning Run');
      if (env['PREVIEW_LONG'] == '1') {
        final splits = [
          for (var i = 0; i < 42; i++)
            StravaSplit(
              distance: 1000,
              movingTime: 330 + (i * 37) % 50,
              elevationDifference: 0,
            ),
        ];
        activity = activity.copyWith(
          name: 'Virgin Money London Marathon with the whole club',
          distance: const Value(42195),
          movingTime: 15123,
          averageSpeed: const Value(2.79),
          elevationGain: const Value(1240),
          splitsJson: Value(encodeSplits(metric: splits, standard: splits)),
        );
      }
      final scene = MapScene.of(
        activity,
        ActivityFormat(
          l10n: lookupAppLocalizations(Locale(lang)),
          locale: lang,
          units: env['PREVIEW_UNITS'] == 'mi' ? Units.mi : Units.km,
        ),
        env['PREVIEW_HIDE'] == '1'
            ? const RoutePrivacy(hide: true, angle: 1)
            : const RoutePrivacy(),
      )!;
      final codec = await ui.instantiateImageCodec(
        File('assets/templates/good-dog.jpg').readAsBytesSync(),
      );
      final photo = (await codec.getNextFrame()).image;
      MapVideo video(String photoId, MapLayout layout) => MapVideo(
            activityId: 1,
            photoId: photoId,
            layout: layout,
            chosen: env['PREVIEW_ALL'] == '1' ? MapStat.values.toSet() : null,
          );
      final videos = [
        for (final c in mapColours) video(c.photoId, MapLayout.side),
        video('template:good-dog', MapLayout.side),
        video(mapColours[1].photoId, MapLayout.big),
        video('template:good-dog', MapLayout.big),
      ];
      const size = Size(270, 480);
      const moments = [3.2, 9.0];
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (final (x, video) in videos.indexed) {
        for (final (y, t) in moments.indexed) {
          canvas
            ..save()
            ..translate(x * (size.width + 6), y * (size.height + 6))
            ..clipRect(Offset.zero & size);
          scene.paint(canvas, size, t, video, photo: photo);
          canvas.restore();
        }
      }
      final image = await recorder.endRecording().toImage(
            (videos.length * (size.width + 6)).round(),
            (moments.length * (size.height + 6)).round(),
          );
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${out.path}/map-$lang.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
