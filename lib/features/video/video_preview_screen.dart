import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/templates/template_cards.dart';
import 'package:run4share/features/templates/template_preview_screen.dart';
import 'package:run4share/features/templates/template_start.dart';
import 'package:run4share/features/video/scene_stats.dart';
import 'package:run4share/features/video/video_template_view.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';
import 'package:run4share/shared/widgets/pro_badge.dart';
import 'package:run4share/shared/widgets/stage_page.dart';

/// A video template playing with sample figures, or the chosen workout's,
/// and the steps to use it.
/// Anyone can look; using a Pro one needs Pro.
class VideoPreviewScreen extends ConsumerWidget {
  const VideoPreviewScreen({
    required this.templateId,
    this.activityId,
    this.embedded = false,
    super.key,
  });

  final String templateId;

  /// Beside the list of templates, on an open Duo.
  final bool embedded;

  /// The workout already chosen on Create; null: it's asked next.
  final int? activityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final template = videoTemplateById(templateId);
    final back = IconButton(
      icon: const Icon(AppIcons.back, size: 30),
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: () => context.pop(),
    );
    if (template == null) return Scaffold(appBar: AppBar(leading: back));
    final isPro = ref.watch(isProProvider);
    final locked = template.pro && !isPro;

    final id = activityId;
    final activity =
        id == null ? null : ref.watch(activityByIdProvider(id)).value;
    final stats = activity == null
        ? null
        : SceneStats.of(activity, activityFormat(context, ref));
    final fits = stats != null &&
        FeaturedVideo(template).missing(l10n, stats.data) == null;

    void use() {
      ref.track(
        locked ? AnalyticsEvent.proGate : AnalyticsEvent.templateUse,
        locked
            ? {'feature': videoNewId(template.id)}
            : {'template_id': template.id, 'which': 'video'},
      );
      if (!locked) {
        ref.read(newItemsProvider.notifier).used(videoNewId(template.id));
      }
      if (!locked && fits) {
        startVideoTemplate(
          context,
          ref,
          template: template,
          activityId: activity!.id,
        );
        return;
      }
      unawaited(
        context.push(
          locked ? AppRoutes.pro : AppRoutes.videoActivity(template.id),
        ),
      );
    }

    final player = Semantics(
      image: true,
      label: template.name,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: VideoTemplateView(
          template: template,
          stats: fits ? stats : null,
          watermark: !isPro,
        ),
      ),
    );
    final about = fits
        ? l10n.videoYours(videoTemplateLength.inSeconds)
        : l10n.videoSample(videoTemplateLength.inSeconds);
    final steps = [
      for (final (i, step) in [
        if (!fits) l10n.templateStep1,
        l10n.videoStep2,
      ].indexed)
        StepRow(number: i + 1, text: step),
    ];
    final button = AppButton(label: l10n.templateUse, onPressed: use);
    final badge = locked ? const ProBadge() : null;
    if (embedded) {
      return StageColumn(
        stage: player,
        title: template.name,
        badge: badge,
        subtitle: about,
        footer: button,
      );
    }
    if (context.windowShape.hasRail) {
      return StagePage(
        stage: player,
        title: template.name,
        badge: badge,
        subtitle: about,
        controls: context.windowShape.isWide ? steps : const [],
        footer: button,
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: back,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(template.name)),
            if (locked) ...[
              const SizedBox(width: AppSpacing.sm),
              const ProBadge(),
            ],
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                children: [
                  const SizedBox(height: AppSpacing.sm),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 432),
                      child: player,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    about,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ...steps,
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: button,
            ),
          ],
        ),
      ),
    );
  }
}
