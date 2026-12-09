import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run4share/features/video/video_exporter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('run4share/video');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  const job = VideoJob(
    input: 'in.mov',
    output: 'out.mp4',
    overlays: [
      VideoOverlay('a.png'),
      VideoOverlay('b.png', Duration(microseconds: 66666)),
    ],
    fade: Duration(milliseconds: 900),
    behindClouds: true,
    width: 1080,
    height: 1350,
    start: Duration(seconds: 2),
    end: Duration(seconds: 12),
    crop: Rect.fromLTWH(0.25, 0.125, 0.5, 0.75),
    sound: false,
  );

  test('sends the whole job and passes progress on', () async {
    Map<Object?, Object?>? sent;
    messenger.setMockMethodCallHandler(channel, (call) async {
      sent = call.arguments as Map<Object?, Object?>;
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(const MethodCall('progress', 0.5)),
        (_) {},
      );
      return null;
    });
    final progress = <double>[];
    await DeviceVideoExporter().export(job, onProgress: progress.add);
    expect(sent, {
      'input': 'in.mov',
      'output': 'out.mp4',
      'overlays': ['a.png', 'b.png'],
      'overlayStartsMs': [0, 67],
      'fadeMs': 900,
      'behindClouds': true,
      'width': 1080,
      'height': 1350,
      'startMs': 2000,
      'endMs': 12000,
      'left': 0.25,
      'top': 0.125,
      'cropWidth': 0.5,
      'cropHeight': 0.75,
      'sound': false,
    });
    expect(progress, [0.5]);
  });

  test("the phone's errors become VideoException", () async {
    for (final (code, failure) in [
      ('unreadable', VideoFailure.unreadable),
      ('noVideo', VideoFailure.unreadable),
      ('cancelled', VideoFailure.cancelled),
      ('anything', VideoFailure.failed),
    ]) {
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: code),
      );
      await expectLater(
        DeviceVideoExporter().export(job),
        throwsA(
          isA<VideoException>().having((e) => e.failure, 'failure', failure),
        ),
      );
    }
  });

  test('centredCrop keeps the middle and fills the format', () {
    final wide = centredCrop(width: 1920, height: 1080, ratio: 9 / 16);
    expect(wide.height, 1);
    expect(wide.width, closeTo(0.3164, 0.0001));
    expect(wide.center.dx, closeTo(0.5, 1e-9));

    final tall = centredCrop(width: 1080, height: 1920, ratio: 1);
    expect(tall.width, 1);
    expect(tall.height, closeTo(0.5625, 1e-9));

    final same = centredCrop(width: 1080, height: 1920, ratio: 9 / 16);
    expect(same.width, closeTo(1, 1e-9));
    expect(same.height, closeTo(1, 1e-9));
  });
}
