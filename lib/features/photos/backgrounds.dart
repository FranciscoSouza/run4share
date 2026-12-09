import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/photos/photo_library.dart';

/// Plain backgrounds for a route drawn without a photo (Francisco, Dec
/// 2026: tap the route on an activity card, choose a background). Photo
/// ID `background:<name>`, a vertical gradient drawn on demand, so crop,
/// editor, export and "Edit again" need no other change.
const backgroundPrefix = 'background:';

@immutable
class RouteBackground {
  const RouteBackground(this.name, this.top, this.bottom);

  final String name;
  final Color top;
  final Color bottom;

  String get photoId => '$backgroundPrefix$name';

  LinearGradient get gradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, bottom],
      );
}

const routeBackgrounds = <RouteBackground>[
  RouteBackground('night', Color(0xFF0E1220), Color(0xFF2B3560)),
  RouteBackground('ocean', Color(0xFF0B2A44), Color(0xFF0077BD)),
  RouteBackground('forest', Color(0xFF0F2E22), Color(0xFF2F6B4F)),
  RouteBackground('sunset', Color(0xFF3B2E5A), Color(0xFFE8955E)),
  RouteBackground('ember', Color(0xFF2A0F0F), Color(0xFFC0533A)),
  RouteBackground('sand', Color(0xFFC9A47A), Color(0xFF7A5A3E)),
  RouteBackground('slate', Color(0xFF4A5560), Color(0xFF1E252C)),
  RouteBackground('black', Color(0xFF000000), Color(0xFF1A1A1A)),
];

RouteBackground? backgroundById(String photoId) {
  if (!photoId.startsWith(backgroundPrefix)) return null;
  final name = photoId.substring(backgroundPrefix.length);
  for (final b in routeBackgrounds) {
    if (b.name == name) return b;
  }
  return null;
}

/// A 9:16 PNG of [background], [maxSide] on its long side.
Future<Uint8List?> renderBackground(
  RouteBackground background,
  int maxSide,
) async {
  final height = maxSide.toDouble();
  final width = (maxSide * 9 / 16).roundToDouble();
  final rect = Rect.fromLTWH(0, 0, width, height);
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    rect,
    Paint()..shader = background.gradient.createShader(rect),
  );
  final image =
      await recorder.endRecording().toImage(width.toInt(), height.toInt());
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

class WithBackgrounds implements PhotoLibrary {
  WithBackgrounds(this._photos);

  final PhotoLibrary _photos;

  @override
  Future<String?> pick({bool videos = false}) => _photos.pick(videos: videos);

  @override
  Future<Uint8List?> preview(String photoId, {required int maxSide}) async {
    final background = backgroundById(photoId);
    if (background == null) {
      return await _photos.preview(photoId, maxSide: maxSide);
    }
    // The export asks for up to 3072; 1920 is the image's own height.
    return await renderBackground(background, maxSide.clamp(64, 1920));
  }

  @override
  Future<Uint8List?> thumbnail(String photoId, {required int size}) async {
    final background = backgroundById(photoId);
    if (background == null) return await _photos.thumbnail(photoId, size: size);
    return await renderBackground(background, size.clamp(64, 1920));
  }
}
