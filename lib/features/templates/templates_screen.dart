import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/features/activities/activity_format.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/pro/pro.dart';
import 'package:run4share/features/templates/template_canvas.dart';
import 'package:run4share/features/templates/template_info.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/new_badge.dart';
import 'package:run4share/shared/widgets/sport_filter.dart';

/// Every template in two columns ("See all" on Home), with a sport filter
/// on top (Francisco, Dec 2026).
class TemplatesScreen extends ConsumerStatefulWidget {
  const TemplatesScreen({super.key});

  @override
  ConsumerState<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends ConsumerState<TemplatesScreen> {
  /// Null: All.
  SportKind? _sport;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final counts = sportCounts([for (final t in storyTemplates) t.sport]);
    final templates = [
      for (final t in storyTemplates)
        if (_sport == null || filterSport(t.sport) == _sport) t,
    ];
    final textTheme = Theme.of(context).textTheme;
    final isPro = ref.watch(isProProvider);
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
          SportFilter(
            counts: counts,
            // No counts on templates (Francisco, Dec 2026).
            showCounts: false,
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
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.xl,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.md,
                mainAxisSpacing: AppSpacing.lg,
                // A 9:16 tile plus room for the name under it.
                childAspectRatio: 9 / 16 * 0.86,
              ),
              itemCount: templates.length,
              itemBuilder: (context, index) {
                final template = templates[index];
                return Semantics(
                  button: true,
                  label: '${template.name}, '
                      '${templateWhat(l10n, template, isPro: isPro)}',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () {
                      ref.track(AnalyticsEvent.templateOpen, {
                        'template_id': template.id,
                        'from': 'see_all',
                      });
                      unawaited(context.push(AppRoutes.template(template.id)));
                    },
                    borderRadius: BorderRadius.circular(AppRadius.thumb),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius:
                                BorderRadius.circular(AppRadius.thumb),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width: 180,
                                    height: 320,
                                    child: TemplateCanvas(
                                      template: template,
                                      watermark: false,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: ItemBadge(
                                    itemId: templateNewId(template.id),
                                    pro: templateLocked(template, isPro: isPro),
                                    both: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          template.name,
                          style: textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
