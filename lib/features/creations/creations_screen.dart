import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/clock.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/tab_scroll.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/data/creation_repository.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/creations/creation_detail_screen.dart';
import 'package:run4share/features/creations/creation_image.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/app_header.dart';
import 'package:run4share/shared/widgets/buttons.dart';
import 'package:run4share/shared/widgets/icon_tile.dart';
import 'package:run4share/shared/widgets/play_mark.dart';
import 'package:run4share/shared/widgets/side_rail.dart';

/// My Creations tab: every saved or shared image, newest first.
class CreationsScreen extends ConsumerStatefulWidget {
  const CreationsScreen({super.key});

  @override
  ConsumerState<CreationsScreen> createState() => _CreationsScreenState();
}

class _CreationsScreenState extends ConsumerState<CreationsScreen> {
  /// The one shown beside the list on an open Duo; null: the newest.
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final creations = ref.watch(creationsProvider).value;

    final wide = context.windowShape.isWide;
    final selected = !wide
        ? null
        : creations?.where((c) => c.id == _selected).firstOrNull ??
            creations?.firstOrNull;
    final page = SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppHeader(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.creationsTitle,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                ),
                Text(
                  l10n.creationsCount(creations?.length ?? 0),
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ],
            ),
          ),
          if (creations != null && creations.isNotEmpty)
            Expanded(
              child: _CreationsGrid(
                creations: creations,
                columns: switch (context.windowShape) {
                  WindowShape.phone || WindowShape.closed => 2,
                  WindowShape.wide => 3,
                  WindowShape.tall => 4,
                },
                selected: selected?.id,
                onSelect: wide ? (id) => setState(() => _selected = id) : null,
              ),
            )
          else
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Column(
                    children: [
                      const IconTile(
                        icon: AppIcons.image,
                        size: 72,
                        background: AppColors.primary95,
                        foreground: AppColors.primary40,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        l10n.creationsEmptyTitle,
                        style: theme.textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.creationsEmptyBody,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: muted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        label: l10n.creationsEmptyAction,
                        onPressed: () => context.go(AppRoutes.activities),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    // Nothing made yet: the message has the whole window.
    if (selected == null) return page;
    return TwoPanes(
      left: page,
      right: CreationDetailScreen(
        key: ValueKey(selected.id),
        creationId: selected.id,
        embedded: true,
      ),
    );
  }
}

/// Two columns or more, each image at its own height, like the design.
class _CreationsGrid extends ConsumerWidget {
  const _CreationsGrid({
    required this.creations,
    required this.columns,
    this.selected,
    this.onSelect,
  });

  final List<Creation> creations;
  final int columns;
  final int? selected;

  /// Null: a tap opens the creation's own screen.
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Each image goes to whichever column is shorter so far.
    final lists = [for (var i = 0; i < columns; i++) <Creation>[]];
    final heights = List<double>.filled(columns, 0);
    for (final creation in creations) {
      final column = heights.indexOf(heights.reduce(math.min));
      lists[column].add(creation);
      heights[column] += creation.height / creation.width + 0.25;
    }
    return SingleChildScrollView(
      controller: ref.watch(tabScrollProvider).of(creationsTab),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var c = 0; c < columns; c++) ...[
            if (c > 0) const SizedBox(width: AppSpacing.md + 2),
            Expanded(
              child: Column(
                children: [
                  for (final creation in lists[c])
                    _CreationTile(
                      creation: creation,
                      selected: creation.id == selected,
                      onTap: () => onSelect == null
                          ? context.push(AppRoutes.creation(creation.id))
                          : onSelect!(creation.id),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CreationTile extends ConsumerWidget {
  const _CreationTile({
    required this.creation,
    required this.selected,
    required this.onTap,
  });

  final Creation creation;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final day = creationDay(
      creation.createdAt,
      ref.watch(clockProvider)(),
      today: l10n.creationsToday,
      yesterday: l10n.creationsYesterday,
      date: (d) => DateFormat('d MMM', locale).format(d),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Semantics(
        button: true,
        label: [
          creation.activityName,
          if (creation.isVideo) l10n.videoLabel,
          day,
        ].join(', '),
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                foregroundDecoration: !selected
                    ? null
                    : BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border.all(
                          color: theme.colorScheme.primary,
                          width: 3,
                        ),
                      ),
                child: Stack(
                  children: [
                    CreationImage(creation: creation, cacheWidth: 500),
                    if (creation.isVideo)
                      const Positioned(top: 8, left: 8, child: PlayMark()),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text.rich(
                TextSpan(
                  text: creation.activityName,
                  style: theme.textTheme.titleMedium,
                  children: [
                    TextSpan(
                      text: ' · $day',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
