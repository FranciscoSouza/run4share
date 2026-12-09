import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/features/video/loop_clock.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/l10n.dart';

VideoTemplate? _sceneOf(String photoId) => photoId.startsWith(scenePrefix)
    ? videoTemplateById(photoId.substring(scenePrefix.length))
    : null;

/// Serves a still of a video template's scene, without figures, for photo
/// IDs `video:<template ID>`: theme and effect thumbnails and "Edit again"
/// then treat a scene like any photo. The scene itself is drawn live.
class WithScenes implements PhotoLibrary {
  WithScenes(this._photos);

  final PhotoLibrary _photos;

  /// Only ever shown small.
  static const _maxSide = 960;

  @override
  Future<String?> pick({bool videos = false}) => _photos.pick(videos: videos);

  @override
  Future<Uint8List?> preview(String photoId, {required int maxSide}) async {
    final scene = _sceneOf(photoId);
    if (scene == null) return await _photos.preview(photoId, maxSide: maxSide);
    return await _still(scene, maxSide.clamp(64, _maxSide));
  }

  @override
  Future<Uint8List?> thumbnail(String photoId, {required int size}) async {
    final scene = _sceneOf(photoId);
    if (scene == null) return await _photos.thumbnail(photoId, size: size);
    return await _still(scene, size.clamp(64, _maxSide));
  }

  Future<Uint8List?> _still(VideoTemplate scene, int height) async {
    final width = (height * 9 / 16).round();
    // No figure is drawn, so whose they are and the language don't matter.
    final stats = SceneStats.of(
      sampleActivityFor(scene.sport, name: ''),
      ActivityFormat(
        l10n: lookupAppLocalizations(const Locale('en')),
        locale: 'en',
        units: Units.km,
      ),
    );
    final recorder = ui.PictureRecorder();
    paintVideoTemplate(
      Canvas(recorder),
      Size(width.toDouble(), height.toDouble()),
      scene,
      stillMoment.inMicroseconds / 1e6,
      stats,
      watermark: false,
      figures: false,
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
      picture.dispose();
    }
  }
}
