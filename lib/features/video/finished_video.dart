import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/rate/rate_prompt.dart';
import 'package:run4share/features/share/share_actions.dart';
import 'package:run4share/features/share/share_screen.dart' show storyHashtag;
import 'package:run4share/features/video/video_exporter.dart';
import 'package:run4share/l10n/l10n.dart';

enum VideoAction { save, instagram, strava, more }

/// An MP4 the app made, from a template or the user's clip, and what can
/// be done with it.
class FinishedVideo {
  FinishedVideo({
    required this.path,
    required this.width,
    required this.height,
    required this.stillAt,
    required this.activityId,
    required this.activityName,
    required this.format,
    required this.settings,
    required this.tracked,
  });

  final String path;
  final int width;
  final int height;

  /// The moment My Creations shows.
  final Duration stillAt;

  /// Null for a recap, made from many.
  final int? activityId;
  final String activityName;
  final ShareFormat format;

  /// What it was made with, for My Creations.
  final Map<String, Object?> settings;

  /// Analytics parameters: never workout values.
  final Map<String, Object> tracked;

  /// Its creation, once it's in My Creations.
  int? _creation;

  /// Saves or shares it, and keeps it in My Creations the first time.
  /// [say] gets what to tell the user: before the share sheet covers the
  /// screen, for the hashtag. Returns the creation to show on the Saved
  /// screen, when it was saved to Photos.
  Future<int?> run(
    WidgetRef ref,
    AppLocalizations l10n,
    VideoAction action, {
    required ValueChanged<String> say,
    Future<void> Function()? thenStrava,
  }) async {
    // Read before anything is waited for: the screen may be gone later.
    final actions = ref.read(shareActionsProvider);
    final rate = ref.read(ratePromptProvider);
    final analytics = ref.read(analyticsProvider);
    final creations = ref.read(creationRepositoryProvider);
    final exporter = ref.read(videoExporterProvider);
    final now = ref.read(clockProvider)();
    analytics.event(
      AnalyticsEvent.export,
      {'action': action.name, ...tracked},
    );
    await _keep(creations, exporter, now);
    try {
      switch (action) {
        case VideoAction.save:
          await actions.saveVideo(path);
          await rate.recordSave();
          // Without a creation there's no Saved screen: say it here.
          if (_creation == null) say(l10n.savedTitle);
          return _creation;
        case VideoAction.strava:
          // In Photos first: Strava's API can't attach it (phase 40).
          await actions.saveVideo(path);
          await rate.recordSave();
          await thenStrava?.call();
        case VideoAction.instagram:
          await actions.copyText(storyHashtag);
          say(l10n.shareHashtagCopied(storyHashtag));
          await actions.shareFile(path);
        case VideoAction.more:
          await actions.shareFile(path);
      }
    } on SaveException catch (e) {
      analytics.event(
        AnalyticsEvent.exportFailed,
        {'reason': e.failure.name},
      );
      say(
        e.failure == SaveFailure.noAccess
            ? l10n.shareSaveNoAccess
            : l10n.shareSaveFailed,
      );
    }
    return null;
  }

  /// Not being kept (a full phone) doesn't stop it being saved or shared.
  Future<void> _keep(
    CreationRepository creations,
    VideoExporter exporter,
    DateTime now,
  ) async {
    if (_creation != null) return;
    try {
      final still = await exporter.thumbnails(
        path,
        [stillAt],
        height: 1280,
        exact: true,
      );
      _creation = await creations.addVideo(
        path: path,
        still: still.single,
        width: width,
        height: height,
        activityId: activityId,
        activityName: activityName,
        format: format.name,
        settings: settings,
        now: now,
      );
    } on Object catch (error) {
      debugPrint('Video not kept: $error');
    }
  }
}
