import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/theme_messages.dart';
import 'package:run4share/features/templates/activity_choice.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/l10n.dart';

/// Video template step 1 of 2: whose figures go in the scene. Then the
/// editor, where themes, stickers and effects can be added.
class VideoActivityScreen extends ConsumerWidget {
  const VideoActivityScreen({required this.templateId, super.key});

  final String templateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final template = videoTemplateById(templateId);
    if (template == null) return Scaffold(appBar: AppBar());
    return ActivityChoice(
      name: template.name,
      steps: 2,
      missingFor: (_, data) {
        for (final metric in template.needs) {
          if (data.has(metric)) continue;
          return metric == Metric.elevation
              ? l10n.videoNeedsClimb
              : themeMissingMessage(l10n, metric);
        }
        return null;
      },
      onChosen: (activity) {
        ref.read(templateChoiceProvider.notifier).choose(null);
        ref.read(creationDraftProvider.notifier).set(
              CreationDraft(
                activityId: activity.id,
                photoId: '$scenePrefix${template.id}',
                format: ShareFormat.story,
                crop: const Rect.fromLTWH(0, 0, 1, 1),
                // Not on the scene until one is chosen.
                themeId: stickerThemes.first.id,
              ),
            );
        unawaited(context.push(AppRoutes.editor));
      },
    );
  }
}
