// Runs the app's own exporter on clips already on a simulator, emulator or
// phone, without the screens. Clips: tool/video/check_export.sh makes them.
//   flutter run -t tool/video/device_check.dart --dart-define=DIR=<folder>
// DIR holds in-*.mov and overlay-1080x1920.png, and photo-*.jpg for
// Depth; on Android the default is
// the app's own files folder (push there with adb and run-as).
// --dart-define=MAP_ONLY=true stops after the map videos.
// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider/path_provider.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/depth/subject_segmenter.dart';
import 'package:run4share/features/map_video/map_scene.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/features/video/video_render.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  runApp(const SizedBox());
  const given = String.fromEnvironment('DIR');
  final dir = given.isEmpty
      ? '${(await getApplicationSupportDirectory()).path}/video'
      : given;
  final exporter = DeviceVideoExporter();
  Directory(dir).createSync(recursive: true);
  final clips = Directory(dir)
      .listSync()
      .map((f) => f.path)
      .where((p) => p.split('/').last.startsWith('in-'))
      .toList()
    ..sort();
  // Depth's cut-out of every photo-*.jpg, as cut-*.png.
  for (final photo in Directory(dir).listSync().whereType<File>()) {
    final name = photo.path.split('/').last.split('.').first;
    if (!name.startsWith('photo-')) continue;
    final watch = Stopwatch()..start();
    try {
      final mask = await DeviceSubjectSegmenter().find(
        photo.readAsBytesSync(),
        crop: const Rect.fromLTWH(0, 0, 1, 1),
        ratio: 9 / 16,
      );
      print('CHECK $name: ${mask == null ? 'nothing' : 'found'}, '
          '${watch.elapsedMilliseconds} ms');
      final png = await mask?.toByteData(format: ImageByteFormat.png);
      if (png != null) {
        File('$dir/cut-$name.png').writeAsBytesSync(png.buffer.asUint8List());
      }
    } on Object catch (error) {
      print('CHECK $name: $error, ${watch.elapsedMilliseconds} ms');
    }
  }
  for (final clip in clips) {
    final name = clip.split('/').last.split('.').first.substring(3);
    try {
      final info = await exporter.info(clip);
      final output = '$dir/device-$name.mp4';
      final watch = Stopwatch()..start();
      var updates = 0;
      await exporter.export(
        VideoJob(
          input: clip,
          output: output,
          overlays: [VideoOverlay('$dir/overlay-1080x1920.png')],
          width: 1080,
          height: 1920,
          start: const Duration(milliseconds: 1500),
          end: const Duration(milliseconds: 16500),
          crop: centredCrop(
            width: info.width,
            height: info.height,
            ratio: 9 / 16,
          ),
        ),
        onProgress: (_) => updates++,
      );
      final made = await exporter.info(output);
      print(
        'CHECK $name ${info.width}x${info.height} hdr=${info.hdr} -> '
        '${made.width}x${made.height} ${made.duration.inMilliseconds} ms '
        '${made.frameRate} fps hdr=${made.hdr} sound=${made.sound} '
        'in ${watch.elapsedMilliseconds} ms, $updates updates',
      );
    } on Object catch (error) {
      print('CHECK $name FAILED $error');
    }
  }
  final l10n = lookupAppLocalizations(const Locale('en'));
  final format = ActivityFormat(l10n: l10n, locale: 'en', units: Units.km);
  // The map video: the free one, and the longest on a picture.
  for (final video in [
    MapVideo(activityId: 0, photoId: mapColours.first.photoId),
    const MapVideo(
      activityId: 0,
      photoId: 'template:good-dog',
      layout: MapLayout.big,
      seconds: 15,
    ),
  ]) {
    final name = 'map-${video.layout.name}';
    try {
      final watch = Stopwatch()..start();
      final picture = await rootBundle.load('assets/templates/good-dog.jpg');
      final photo = await decodeImageFromList(picture.buffer.asUint8List());
      final scene = MapScene.of(
        sampleActivityFor(SportKind.run, name: 'Morning Run'),
        format,
        const RoutePrivacy(),
      )!;
      final path = await renderVideo(
        exporter: exporter,
        folder: Directory('$dir/$name'),
        name: name,
        length: video.length,
        paint: (canvas, size, at) => scene.paint(
          canvas,
          size,
          at.inMicroseconds / 1e6,
          video,
          photo: photo,
        ),
      );
      final made = await exporter.info(path);
      print(
        'CHECK $name ${made.width}x${made.height} '
        '${made.duration.inMilliseconds} ms ${made.frameRate} fps, '
        '${File(path).lengthSync() ~/ 1000} kB in '
        '${watch.elapsedMilliseconds} ms',
      );
    } on Object catch (error) {
      print('CHECK $name FAILED $error');
    }
  }
  if (const bool.fromEnvironment('MAP_ONLY')) {
    print('CHECK finished');
    return;
  }
  // Every video template, made as the app makes it.
  for (final template in videoTemplates) {
    try {
      final watch = Stopwatch()..start();
      final stats = SceneStats.of(
        sampleActivityFor(template.sport, name: 'Sample'),
        format,
      );
      final path = await renderVideo(
        exporter: exporter,
        folder: Directory('$dir/t-${template.id}'),
        name: template.id,
        paint: (canvas, size, at) => paintVideoTemplate(
          canvas,
          size,
          template,
          at.inMicroseconds / 1e6,
          stats,
          watermark: true,
        ),
      );
      final made = await exporter.info(path);
      print(
        'CHECK ${template.id} ${made.width}x${made.height} '
        '${made.duration.inMilliseconds} ms ${made.frameRate} fps, '
        '${File(path).lengthSync() ~/ 1000} kB in '
        '${watch.elapsedMilliseconds} ms',
      );
    } on Object catch (error) {
      print('CHECK ${template.id} FAILED $error');
    }
  }
  print('CHECK finished');
}
