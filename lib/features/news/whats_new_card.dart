import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/map_video/map_video.dart';
import 'package:run4share/features/map_video/map_video_view.dart';
import 'package:run4share/features/news/whats_new.dart';
import 'package:run4share/features/templates/template_samples.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/buttons.dart';

/// On top of Home after an update, until it's closed or its button is used.
class WhatsNewCard extends ConsumerWidget {
  const WhatsNewCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(whatsNewProvider)) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colours = theme.colorScheme;

    void close(String action) {
      ref.track(AnalyticsEvent.whatsNew, {'action': action});
      unawaited(ref.read(whatsNewProvider.notifier).close());
    }

    Widget line(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: colours.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        AppSpacing.lg,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colours.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: colours.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: SizedBox(
                      width: 92,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.tile),
                        child: MapVideoView(
                          activity: sampleActivityFor(
                            SportKind.run,
                            name: l10n.onboardingMorningRun,
                          ),
                          video: MapVideo(
                            activityId: 0,
                            photoId: mapColours.first.photoId,
                            seconds: 6,
                          ),
                          sample: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  l10n.whatsNewTitle,
                                  style: theme.textTheme.headlineSmall,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(AppIcons.close),
                              tooltip: MaterialLocalizations.of(context)
                                  .closeButtonTooltip,
                              onPressed: () => close('close'),
                            ),
                          ],
                        ),
                        line(AppIcons.route, l10n.whatsNewMap),
                        line(AppIcons.grid, l10n.whatsNewTemplates),
                        line(AppIcons.bell, l10n.whatsNewReminder),
                        line(AppIcons.shield, l10n.whatsNewPrivacy),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: l10n.mapVideoUse,
                onPressed: () {
                  close('map');
                  unawaited(context.push(AppRoutes.mapVideoActivity));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
