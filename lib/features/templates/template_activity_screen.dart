import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/templates/activity_choice.dart';
import 'package:run4share/features/templates/template_cards.dart';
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
      missingFor: (_, data) => FeaturedPhoto(template).missing(l10n, data),
      onChosen: (activity) => unawaited(
        startTemplate(
          context,
          ref,
          template: template,
          activityId: activity.id,
        ),
      ),
    );
  }
}
