import 'dart:io';

import 'package:path_provider/path_provider.dart';

const _clipEndings = ['.mov', '.mp4', '.m4v', '.3gp', '.webm', '.mkv'];

/// Finished videos another app may still be reading; each new one
/// replaces the last.
const _finished = ['videos', 'share_plus'];

/// Deletes the copies the system picker made of clips the user worked on
/// before the app closed: nothing uses them any more, and they are big.
/// Called at start-up, before anything can be picked.
Future<void> forgetPickedClips({List<Directory>? folders}) async {
  try {
    // On iPhone the picker uses tmp, which isn't path_provider's cache.
    final all =
        folders ?? [await getTemporaryDirectory(), Directory.systemTemp];
    for (final folder in all) {
      if (!folder.existsSync()) continue;
      for (final entry in folder.listSync(followLinks: false)) {
        final name = entry.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
        if (entry is File) {
          _deleteClip(entry);
        } else if (entry is Directory && !_finished.contains(name)) {
          // Android's picker gives each clip a folder of its own.
          entry.listSync(followLinks: false).whereType<File>().forEach(
                _deleteClip,
              );
        }
      }
    }
  } on FileSystemException {
    // Tried again at the next start.
  }
}

void _deleteClip(File file) {
  final path = file.path.toLowerCase();
  if (_clipEndings.any(path.endsWith)) file.deleteSync();
}
