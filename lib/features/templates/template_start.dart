import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/activities/strava_sync.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/photos/template_pictures.dart';
import 'package:run4share/features/privacy/route_privacy.dart';
import 'package:run4share/features/settings/units.dart';
import 'package:run4share/features/stickers/extra_sticker_view.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/l10n.dart';

/// Sets the draft for [activityId] on [photoId] and opens the editor:
/// the template's theme, position, style and the extras the activity can
/// draw (one note for the rest), else the last theme used. Used after the
/// crop step, and straight from choosing an activity when a template's
/// own picture was chosen (no crop: it already has the format). [extras]
/// are added as well (the route on a chosen background).
Future<void> startDraft(
  BuildContext context,
  WidgetRef ref, {
  required int activityId,
  required String photoId,
  required ShareFormat format,
  required Rect crop,
  List<ExtraSticker> extras = const [],
}) async {
  final l10n = context.l10n;
  final db = ref.read(appDatabaseProvider);
  final template = templateById(ref.read(templateChoiceProvider));
  final theme = template?.theme ??
      themeById(await db.readPreference(themePreference)) ??
      stickerThemes.first;
  final (templateExtras, missing) = template == null || template.extras.isEmpty
      ? (const <ExtraSticker>[], const <String>[])
      : await _templateExtras(ref, template, activityId, l10n);
  ref.read(creationDraftProvider.notifier).set(
        CreationDraft(
          activityId: activityId,
          photoId: photoId,
          format: format,
          crop: crop,
          themeId: theme.id,
          // A template places the sticker to suit its picture.
          sticker: StickerPlacement(
            center: template?.stickerCenter ?? theme.position,
          ),
          style: template?.style ?? const StickerStyle(),
          extras: [
            ...templateExtras,
            // Numbered after the template's.
            for (final (i, extra) in extras.indexed)
              ExtraSticker(
                id: templateExtras.length + i + 1,
                kind: extra.kind,
                value: extra.value,
                placement: extra.placement,
                colour: extra.colour,
              ),
          ],
        ),
      );
  await db.writePreference(formatPreference, format.name);
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final editor = context.push(AppRoutes.editor);
  // One note for whatever the activity couldn't draw.
  if (missing.isNotEmpty) {
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.templateExtraMissing(missing.join(', ')))),
    );
  }
  await editor;
}

/// [template] with the activity [activityId]: straight to the editor on
/// the chosen one of its pictures, else through the gallery and crop.
Future<void> startTemplate(
  BuildContext context,
  WidgetRef ref, {
  required StoryTemplate template,
  required int activityId,
}) async {
  final picture = ref.read(templatePictureProvider);
  ref.read(templateChoiceProvider.notifier).choose(template.id);
  if (picture == null) {
    await context.push(AppRoutes.choosePhoto(activityId));
    return;
  }
  await startDraft(
    context,
    ref,
    activityId: activityId,
    photoId: templatePictureId(picture),
    format: template.format,
    // The pictures are already 9:16.
    crop: const Rect.fromLTWH(0, 0, 1, 1),
  );
}

/// The video [template] with an activity's figures, in the editor.
void startVideoTemplate(
  BuildContext context,
  WidgetRef ref, {
  required VideoTemplate template,
  required int activityId,
}) {
  ref.read(templateChoiceProvider.notifier).choose(null);
  ref.read(creationDraftProvider.notifier).set(
        CreationDraft(
          activityId: activityId,
          photoId: '$scenePrefix${template.id}',
          format: ShareFormat.story,
          crop: const Rect.fromLTWH(0, 0, 1, 1),
          // Not on the scene until one is chosen.
          themeId: stickerThemes.first.id,
        ),
      );
  unawaited(context.push(AppRoutes.editor));
}

/// The template's extras this activity can draw. Strava's streams (heart
/// rate, pace, elevation) are fetched first, as the editor would, so a
/// chart isn't dropped only because they weren't cached yet.
Future<(List<ExtraSticker>, List<String>)> _templateExtras(
  WidgetRef ref,
  StoryTemplate template,
  int activityId,
  AppLocalizations l10n,
) async {
  final repo = ref.read(activityRepositoryProvider);
  var activity = await repo.byId(activityId);
  if (activity == null) return (const <ExtraSticker>[], const <String>[]);
  if (activity.source == ActivitySource.strava) {
    try {
      await ref
          .read(stravaSyncProvider.notifier)
          .fetchDetails(activity)
          .timeout(const Duration(seconds: 10));
    } on Object catch (error) {
      debugPrint('Template details failed: $error');
    }
    activity = await repo.byId(activityId) ?? activity;
  }
  final gearId = activity.gearId;
  final facts = StickerFacts(
    activity: activity,
    units: ref.read(unitsProvider),
    gear: gearId == null ? null : await repo.gearById(gearId),
    routePrivacy: ref.read(routePrivacyProvider),
  );
  return templateExtrasFor(
    template,
    facts,
    history: await repo.watchAll().first,
    l10n: l10n,
  );
}
