import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/templates/template_cards.dart';
import 'package:run4share/features/templates/template_preview_screen.dart';
import 'package:run4share/features/video/video_preview_screen.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/side_rail.dart';
import 'package:run4share/shared/widgets/sport_filter.dart';

/// Every template in two columns ("See all" on Home), with a sport filter
/// on top (Francisco, Dec 2026). Moving and Still are two sections, moving
/// first (Francisco, 8 and 11 Dec 2026).
class TemplatesScreen extends ConsumerStatefulWidget {
  const TemplatesScreen({this.activityId, super.key});

  /// From Create: the workout they're for. They show its figures, and those
  /// it can't fill aren't listed.
  final int? activityId;

  @override
  ConsumerState<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends ConsumerState<TemplatesScreen> {
  /// Null: All.
  SportKind? _sport;
  bool _moving = true;

  /// The template shown beside the list on an open Duo; null: the first.
  String? _shown;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isPro = ref.watch(isProProvider);
    final id = widget.activityId;
    final activity =
        id == null ? null : ref.watch(activityByIdProvider(id)).value;
    final data = activity == null
        ? null
        : stickerDataFor(activity, activityFormat(context, ref));
    final all = <FeaturedCard>[
      ...videoTemplates.map(FeaturedVideo.new),
      ...storyTemplates.map(FeaturedPhoto.new),
    ].where((c) => data == null || c.missing(l10n, data) == null);
    final sports = sportsIn(all.map((c) => c.sport));
    final cards = [
      for (final c in all)
        if ((c is FeaturedVideo) == _moving &&
            (_sport == null || filterSport(c.sport) == _sport))
          c,
    ];
    final shape = context.windowShape;
    final shown = !shape.isWide
        ? null
        : cards.where((c) => c.itemId == _shown).firstOrNull ??
            cards.firstOrNull;
    final inset = MediaQuery.paddingOf(context);
    final body = Column(
      children: [
        if (shape.hasRail)
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              inset.top + AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.sm,
            ),
            child: SizedBox(
              width: double.infinity,
              child: Semantics(
                header: true,
                child: Text(
                  l10n.templatesTitle,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            AppSpacing.sm,
          ),
          child: MovingOrStill(
            moving: _moving,
            onChanged: (moving) => setState(() => _moving = moving),
          ),
        ),
        SportFilter(
          sports: sports,
          selected: _sport,
          onChanged: (value) {
            ref.track(AnalyticsEvent.sportFilter, {
              'sport': value?.name ?? 'all',
              'from': 'see_all',
            });
            setState(() => _sport = value);
          },
        ),
        Expanded(
          child: CustomScrollView(
            // Each section starts at its top.
            key: ValueKey(_moving),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.xl,
                ),
                sliver: SliverGrid.builder(
                  gridDelegate: templateGridFor(shape),
                  itemCount: cards.length,
                  itemBuilder: (context, index) {
                    final card = cards[index];
                    return TemplateTile(
                      key: ValueKey(card.itemId),
                      card: card,
                      activity: activity,
                      isPro: isPro,
                      selected: card.itemId == shown?.itemId,
                      // Beside its preview only that one moves.
                      playing: !shape.isWide,
                      onTap: () {
                        ref.track(AnalyticsEvent.templateOpen, {
                          'template_id': card.id,
                          'from': 'see_all',
                        });
                        if (shape.isWide) {
                          setState(() => _shown = card.itemId);
                          return;
                        }
                        unawaited(
                          context.push(card.route(activityId: activity?.id)),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
    if (shape.hasRail) {
      return RailScaffold(
        top: const [RailBack()],
        bottom: const [RailTabs()],
        body: !shape.isWide
            ? body
            : TwoPanes(
                left: body,
                right: switch (shown) {
                  null => const SizedBox.shrink(),
                  final FeaturedVideo video => VideoPreviewScreen(
                      key: ValueKey(video.itemId),
                      templateId: video.id,
                      activityId: activity?.id,
                      embedded: true,
                    ),
                  final FeaturedCard photo => TemplatePreviewScreen(
                      key: ValueKey(photo.itemId),
                      templateId: photo.id,
                      activityId: activity?.id,
                      embedded: true,
                    ),
                },
              ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.back, size: 30),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.templatesTitle),
      ),
      body: body,
    );
  }
}
