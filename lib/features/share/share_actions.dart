import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

enum SaveFailure {
  /// The user refused access to Photos.
  noAccess,

  /// Anything else (full storage, unsupported format...).
  failed,
}

class SaveException implements Exception {
  const SaveException(this.failure, [this.cause]);

  final SaveFailure failure;
  final Object? cause;

  @override
  String toString() => 'SaveException($failure, $cause)';
}

/// Where a finished image can go, behind an interface for tests.
abstract interface class ShareActions {
  /// Adds [png] to the phone's photos: in a "run4share" album on Android,
  /// in Recents on iPhone.
  Future<void> saveToPhotos(Uint8List png, {required String name});

  /// Adds the MP4 at [path] to the phone's photos, where images go.
  Future<void> saveVideo(String path);

  /// Opens the system share sheet with the file at [path] (PNG or MP4).
  Future<void> shareFile(String path);

  /// Opens the system share sheet with [text] (the invite).
  Future<void> shareText(String text);

  /// Puts [png] on the clipboard as an image, to paste into a story.
  /// False when the phone wouldn't take it.
  Future<bool> copyImage(Uint8List png);

  /// Puts [text] on the clipboard (the story hashtag).
  Future<void> copyText(String text);

  /// Opens the Strava activity [stravaId]: in the Strava app when it's
  /// installed, else on strava.com. False when nothing opened.
  Future<bool> openStravaActivity(String stravaId);
}

class DeviceShareActions implements ShareActions {
  static const album = 'run4share';

  /// Only Android gets the album. On iPhone an album needs full access to
  /// the photo library (and its usage text, which the app doesn't have:
  /// asking without it crashes the app), so images are saved with the
  /// add-only permission instead and the app never sees the library.
  static bool get useAlbum => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> saveToPhotos(Uint8List png, {required String name}) =>
      _save((album) => Gal.putImageBytes(png, album: album, name: name));

  @override
  Future<void> saveVideo(String path) =>
      _save((album) => Gal.putVideo(path, album: album));

  Future<void> _save(Future<void> Function(String? album) put) async {
    final toAlbum = useAlbum;
    try {
      if (!await Gal.hasPermission(toAlbum: toAlbum) &&
          !await Gal.requestPermission(toAlbum: toAlbum)) {
        throw const SaveException(SaveFailure.noAccess);
      }
      await put(toAlbum ? album : null);
    } on GalException catch (e) {
      throw SaveException(
        e.type == GalExceptionType.permissionDenied
            ? SaveFailure.noAccess
            : SaveFailure.failed,
        e,
      );
    }
  }

  @override
  Future<void> shareText(String text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  }

  @override
  Future<void> shareFile(String path) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            path,
            mimeType: path.endsWith('.mp4') ? 'video/mp4' : 'image/png',
          ),
        ],
      ),
    );
  }

  @override
  Future<void> copyText(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  @override
  Future<bool> openStravaActivity(String stravaId) async {
    // The Strava app's own link first: its web link only opened the app's
    // home on the iPhone (17 Dec 2026). Then the web page, in the browser.
    for (final (uri, mode) in [
      (
        Uri.parse('strava://activities/$stravaId'),
        LaunchMode.externalApplication,
      ),
      (
        Uri.https('www.strava.com', '/activities/$stravaId'),
        LaunchMode.externalApplication,
      ),
    ]) {
      try {
        if (await launchUrl(uri, mode: mode)) return true;
      } on PlatformException catch (error) {
        debugPrint('Not opened: $uri ($error)');
      }
    }
    return false;
  }

  static const _system = MethodChannel('run4share/system');

  /// Flutter's clipboard is text only: the PNG goes through the app's
  /// cache (Android hands the clipboard a content URI to it; iOS reads the
  /// bytes into the pasteboard).
  @override
  Future<bool> copyImage(Uint8List png) async {
    try {
      final dir = Directory(
        '${(await getTemporaryDirectory()).path}/clipboard',
      )..createSync(recursive: true);
      // One file, replaced each time: the clipboard holds one image.
      final file = File('${dir.path}/run4share-sticker.png');
      await file.writeAsBytes(png, flush: true);
      return await _system.invokeMethod<bool>(
            'copyImage',
            {'path': file.path},
          ) ??
          false;
    } on Object catch (error) {
      debugPrint('Copy failed: $error');
      return false;
    }
  }
}

final shareActionsProvider = Provider<ShareActions>(
  (ref) => DeviceShareActions(),
);
