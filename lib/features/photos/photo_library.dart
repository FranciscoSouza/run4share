import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart'
    show ImagePickerPlatform;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:run4share/features/photos/backgrounds.dart';
import 'package:run4share/features/photos/strava_photos.dart';
import 'package:run4share/features/photos/template_pictures.dart';
import 'package:run4share/features/video/scene_photos.dart';

/// Android 15 and older: the Android Photo Picker, as on Android 16.
/// Otherwise the plugin opens the file browser there, with audio and
/// documents in it when both photos and videos are offered.
void useAndroidPhotoPicker() {
  final platform = ImagePickerPlatform.instance;
  if (platform is ImagePickerAndroid) platform.useAndroidPhotoPicker = true;
}

/// Photo IDs for photos chosen in the system picker: `photo:<uuid>`, a
/// copy in the app's storage (`<documents>/photos/<uuid>.jpg`).
const pickedPhotoPrefix = 'photo:';

/// A clip chosen where photos and videos are both offered: `clip:<path>`,
/// the picker's own copy.
const pickedClipPrefix = 'clip:';

/// Where picked photos are kept: the app's own storage, not the cache, so
/// the crop, the full-size export and "Edit again" work without any
/// access to the photo library.
typedef PhotosFolder = Future<Directory> Function();

Future<Directory> appPhotosFolder() async {
  final docs = await getApplicationDocumentsDirectory();
  return await Directory(p.join(docs.path, 'photos')).create(recursive: true);
}

final photosFolderProvider = Provider<PhotosFolder>((ref) => appPhotosFolder);

/// The photos run4share works with, behind an interface so tests can fake
/// it. Photos are chosen in the system picker (Android Photo Picker,
/// iPhone PHPicker), which needs no photo-library permission (Google
/// Play's Photo and Video Permissions policy).
abstract interface class PhotoLibrary {
  /// Opens the system picker and keeps a copy of the chosen photo; its ID,
  /// or null if the user backed out. With [videos] clips are offered too;
  /// a chosen one comes back as [pickedClipPrefix] and its path.
  Future<String?> pick({bool videos = false});

  /// A thumbnail no bigger than [size] on its longest side.
  Future<Uint8List?> thumbnail(String photoId, {required int size});

  /// The photo no bigger than [maxSide] on its longest side, upright.
  Future<Uint8List?> preview(String photoId, {required int maxSide});
}

/// The kept copy of [photoId] in [folder], or null if it isn't a picked
/// photo.
File? pickedPhotoFile(Directory folder, String photoId) {
  if (!photoId.startsWith(pickedPhotoPrefix)) return null;
  // basename: an ID can't point outside the folder.
  final name = p.basename(photoId.substring(pickedPhotoPrefix.length));
  return File(p.join(folder.path, '$name.jpg'));
}

/// Deletes kept copies that no creation uses (at start-up, and after a
/// creation is deleted). Photos being edited and not saved yet don't
/// survive a restart anyway.
Future<void> forgetUnusedPhotoCopies(
  Directory folder,
  Set<String> used,
) async {
  if (!folder.existsSync()) return;
  final keep = {
    for (final id in used)
      if (pickedPhotoFile(folder, id) case final file?) p.basename(file.path),
  };
  for (final entry in folder.listSync()) {
    if (entry is File && !keep.contains(p.basename(entry.path))) {
      entry.deleteSync();
    }
  }
}

/// Whether the picker gave a video: what it says, else the file's ending.
bool isClip(XFile file) {
  if (file.mimeType case final type?) return type.startsWith('video/');
  return const {'.mov', '.mp4', '.m4v', '.3gp', '.webm', '.mkv', '.avi'}
      .contains(p.extension(file.path).toLowerCase());
}

class DevicePhotoLibrary implements PhotoLibrary {
  DevicePhotoLibrary(this._folder, [ImagePicker? picker])
      : _picker = picker ?? ImagePicker();

  final PhotosFolder _folder;
  final ImagePicker _picker;

  static final _random = Random.secure();

  static String _uuid() => [
        for (var i = 0; i < 16; i++)
          _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ].join();

  @override
  Future<String?> pick({bool videos = false}) async {
    // Above the 3072 px export, so nothing the app outputs loses detail;
    // also makes iPhone HEIC come back as JPEG.
    const side = 4096.0;
    const quality = 95;
    // Full metadata would need photo-library permission on iPhone.
    const metadata = false;
    final picked = videos
        ? await _picker.pickMedia(
            maxWidth: side,
            maxHeight: side,
            imageQuality: quality,
            requestFullMetadata: metadata,
          )
        : await _picker.pickImage(
            source: ImageSource.gallery,
            maxWidth: side,
            maxHeight: side,
            imageQuality: quality,
            requestFullMetadata: metadata,
          );
    if (picked == null) return null;
    if (videos && isClip(picked)) return '$pickedClipPrefix${picked.path}';
    final id = '$pickedPhotoPrefix${_uuid()}';
    final file = pickedPhotoFile(await _folder(), id)!;
    await file.writeAsBytes(await picked.readAsBytes(), flush: true);
    return id;
  }

  Future<Uint8List?> _bytes(String photoId) async {
    final file = pickedPhotoFile(await _folder(), photoId);
    // Anything else (an asset ID from before phase 20) is a missing photo.
    if (file == null || !file.existsSync()) return null;
    return await file.readAsBytes();
  }

  // Flutter's decoder applies the EXIF orientation, so what comes back is
  // upright.
  @override
  Future<Uint8List?> preview(String photoId, {required int maxSide}) async {
    final bytes = await _bytes(photoId);
    return bytes == null ? null : await fitWithin(bytes, maxSide);
  }

  @override
  Future<Uint8List?> thumbnail(String photoId, {required int size}) async {
    final bytes = await _bytes(photoId);
    return bytes == null ? null : await fitWithin(bytes, size);
  }
}

final photoLibraryProvider = Provider<PhotoLibrary>(
  (ref) => WithScenes(
    WithBackgrounds(
      WithTemplatePictures(
        WithStravaPhotos(
          DevicePhotoLibrary(ref.watch(photosFolderProvider)),
          ref.watch(stravaPhotoStoreProvider),
        ),
      ),
    ),
  ),
);
