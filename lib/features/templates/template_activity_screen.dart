import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/theme_messages.dart';
import 'package:run4share/features/photos/template_pictures.dart';
import 'package:run4share/features/templates/activity_choice.dart';
import 'package:run4share/features/templates/template_start.dart';
import 'package:run4share/l10n/l10n.dart';

/// Template step 1 of 3: choose an activity. Activities the template's
/// theme can't draw are shown greyed with the reason.
class TemplateActivityScreen extends ConsumerWidget {
  const TemplateActivityScreen({required this.templateId, super.key});

  final String templateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final template = templateById(templateId);
    if (template == null) return Scaffold(appBar: AppBar());
    // A template picture skips the gallery and crop: two steps, not three.
    final picture = ref.watch(templatePictureProvider);
    return ActivityChoice(
      name: template.name,
      steps: picture == null ? 3 : 2,
      missingFor: (_, data) => switch (data.missingFor(template.theme)) {
        final missing? => themeMissingMessage(l10n, missing),
        null => null,
      },
      onChosen: (activity) {
        ref.read(templateChoiceProvider.notifier).choose(template.id);
        unawaited(
          picture == null
              ? context.push(AppRoutes.choosePhoto(activity.id))
              : startDraft(
                  context,
                  ref,
                  activityId: activity.id,
                  photoId: templatePictureId(picture),
                  format: template.format,
                  // The pictures are already 9:16.
                  crop: const Rect.fromLTWH(0, 0, 1, 1),
                ),
        );
      },
    );
  }
}
