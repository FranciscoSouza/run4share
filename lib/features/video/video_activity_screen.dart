import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/templates/activity_choice.dart';
import 'package:run4share/features/templates/template_cards.dart';
import 'package:run4share/features/templates/template_start.dart';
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
      missingFor: (_, data) => FeaturedVideo(template).missing(l10n, data),
      onChosen: (activity) => startVideoTemplate(
        context,
        ref,
        template: template,
        activityId: activity.id,
      ),
    );
  }
}
