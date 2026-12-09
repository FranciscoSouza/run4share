import 'package:flutter/services.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/photos/photo_library.dart';
import 'package:run4share/features/photos/strava_photos.dart';

/// Photo IDs for a template's own pictures: `template:<name>`, served from
/// the asset bundle (`assets/templates/<name>.jpg`). Users expected the
/// template's picture, not a gallery trip (Dec 2026), so a draft can use
/// one; crop, editor, export and "Edit again" need no other change.
const templatePicturePrefix = 'template:';

String templatePictureId(String picture) => '$templatePicturePrefix$picture';

/// The picture name in a `template:` ID, or null for any other photo.
String? templatePictureName(String photoId) =>
    photoId.startsWith(templatePicturePrefix)
        ? photoId.substring(templatePicturePrefix.length)
        : null;

class WithTemplatePictures implements PhotoLibrary {
  WithTemplatePictures(this._photos, {AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;

  final PhotoLibrary _photos;
  final AssetBundle _bundle;

  Future<Uint8List?> _bytes(String name) async {
    if (!templatePhotos.contains(name)) return null;
    final data = await _bundle.load(templatePicturePath(name));
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  @override
  Future<String?> pick({bool videos = false}) => _photos.pick(videos: videos);

  @override
  Future<Uint8List?> preview(String photoId, {required int maxSide}) async {
    final name = templatePictureName(photoId);
    if (name == null) return await _photos.preview(photoId, maxSide: maxSide);
    final bytes = await _bytes(name);
    return bytes == null ? null : await fitWithin(bytes, maxSide);
  }

  @override
  Future<Uint8List?> thumbnail(String photoId, {required int size}) async {
    final name = templatePictureName(photoId);
    if (name == null) return await _photos.thumbnail(photoId, size: size);
    final bytes = await _bytes(name);
    return bytes == null ? null : await fitWithin(bytes, size);
  }
}
