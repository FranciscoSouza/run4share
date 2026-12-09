import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:run4share/app/material.dart';
import 'package:run4share/features/lab/video_trial_screen.dart';
import 'package:run4share/features/settings/settings_screen.dart';
import 'package:run4share/features/video/own_video.dart';
import 'package:run4share/features/video/video_exporter.dart';

import '../helpers/pump_app.dart';
import '../photos/photo_flow_test.dart' show settle;
import '../share/fake_share_actions.dart';
import 'fake_video_exporter.dart';

void main() {
  testWidgets('the trial lays clear stickers over the first 15 seconds', (
    tester,
  ) async {
    final folder = Directory.systemTemp.createTempSync('video_trial');
    addTearDown(() => folder.deleteSync(recursive: true));
    final exporter = FakeVideoExporter();
    final share = FakeShareActions();
    await tester.pumpApp(
      overrides: [
        ...baseOverrides(share: share),
        videoExporterProvider.overrideWithValue(exporter),
        pickVideoProvider.overrideWithValue(() async => 'clip.mov'),
        videoTrialFolderProvider.overrideWithValue(() async => folder),
      ],
    );
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);

    Future<void> tapIn(Type screen, String label) async {
      await tester.scrollUntilVisible(
        find.text(label),
        200,
        scrollable: find
            .descendant(
              of: find.byType(screen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(find.text(label));
      await settle(tester);
      await tester.tap(find.text(label));
      await settle(tester);
    }

    await tapIn(SettingsScreen, 'Video trial');
    await tapIn(VideoTrialScreen, '4:5');
    await tapIn(VideoTrialScreen, 'Choose a video');
    // Rendering and writing files need real time.
    await tester.runAsync(() async {
      await tester.tap(find.text('Make the video'));
      for (var i = 0; i < 100 && exporter.jobs.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await settle(tester);

    final job = exporter.jobs.single;
    expect((job.width, job.height), (1080, 1350));
    expect(job.end - job.start, const Duration(seconds: 15));
    expect(job.crop.width, closeTo(0.45, 0.0001));
    final overlay =
        img.decodePng(File(job.overlays.single.path).readAsBytesSync())!;
    expect((overlay.width, overlay.height), (1080, 1350));
    // Clear where there is no sticker, drawn where there is one.
    expect(overlay.getPixel(5, 5).a, 0);
    expect(overlay.any((p) => p.a == 255), isTrue);

    await tapIn(VideoTrialScreen, 'Save to Photos');
    expect(share.savedVideos, [job.output]);
  });
}
