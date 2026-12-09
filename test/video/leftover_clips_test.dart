import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/features/video/leftover_clips.dart';

void main() {
  test('picked clips go at start-up; finished videos and the rest stay',
      () async {
    final folder = Directory.systemTemp.createTempSync('clips');
    addTearDown(() => folder.deleteSync(recursive: true));
    File file(String name) => File('${folder.path}/$name')
      ..createSync(recursive: true)
      ..writeAsStringSync('x');
    final picked = [file('image_picker_1.MOV'), file('some-uuid/run.mp4')];
    final kept = [
      file('videos/run4share.mp4'),
      file('share_plus/run4share.mp4'),
      file('some-uuid/photo.jpg'),
    ];

    await forgetPickedClips(folders: [folder]);

    expect(picked.where((f) => f.existsSync()), isEmpty);
    expect(kept.every((f) => f.existsSync()), isTrue);
  });
}
