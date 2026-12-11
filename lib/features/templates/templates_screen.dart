import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/data/activity_repository.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/templates/template_cards.dart';
import 'package:run4share/features/video/video_templates.dart';
import 'package:run4share/l10n/l10n.dart';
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
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.back, size: 30),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.templatesTitle),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.sm,
            ),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: true,
                    icon: const Icon(AppIcons.video, size: 18),
                    label: Text(l10n.templatesMoving),
                  ),
                  ButtonSegment(
                    value: false,
                    icon: const Icon(AppIcons.image, size: 18),
                    label: Text(l10n.templatesStill),
                  ),
                ],
                selected: {_moving},
                onSelectionChanged: (s) => setState(() => _moving = s.single),
              ),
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
                    gridDelegate: templateGrid,
                    itemCount: cards.length,
                    itemBuilder: (context, index) {
                      final card = cards[index];
                      return TemplateTile(
                        key: ValueKey(card.itemId),
                        card: card,
                        activity: activity,
                        isPro: isPro,
                        onTap: () {
                          ref.track(AnalyticsEvent.templateOpen, {
                            'template_id': card.id,
                            'from': 'see_all',
                          });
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
      ),
    );
  }
}
