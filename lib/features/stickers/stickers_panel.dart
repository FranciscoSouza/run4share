import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_spacing.dart';
import 'package:run4share/data/database.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/news/new_items.dart';
import 'package:run4share/features/pro/free_items.dart';
import 'package:run4share/features/stickers/activity_labels.dart';
import 'package:run4share/features/stickers/data_sticker_views.dart';
import 'package:run4share/features/stickers/extra_sticker_view.dart';
import 'package:run4share/features/stickers/food.dart';
import 'package:run4share/features/stickers/sticker_catalogue.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/new_badge.dart';
import 'package:run4share/shared/widgets/pro_badge.dart';
import 'package:run4share/shared/widgets/side_panel.dart';

/// The editor's sticker pickers. Labels, people's own text and the neon
/// route are free; the rest is Pro (each tile says which). Text (phase 41):
/// a field to type your own words, then what this activity has: labels it
/// earned, its start time, calories and day of the week. The ready-made
/// phrases and the stamps went (Francisco, 21 Dec 2026); creations that
/// have them still draw them. With [data], Your data instead: shoe, route,
/// charts and splits.
class StickersPanel extends StatefulWidget {
  const StickersPanel({
    required this.facts,
    required this.canReadGear,
    required this.onReconnect,
    required this.history,
    required this.isPro,
    required this.onAdd,
    required this.onClose,
    this.onWrite,
    this.data = false,
    super.key,
  });

  /// Opens the typing screen for a new text.
  final VoidCallback? onWrite;

  /// Shows the Your data stickers rather than the others.
  final bool data;

  /// The activity and what its data stickers draw from.
  final StickerFacts facts;

  /// Whether the Strava connection may read the shoe (gear).
  final bool canReadGear;

  /// Connect to Strava again, to grant the gear permission.
  final VoidCallback onReconnect;

  /// Every stored activity, for run4share's own records.
  final List<Activity> history;
  final bool isPro;
  final void Function(ExtraKind kind, String value) onAdd;
  final VoidCallback onClose;

  @override
  State<StickersPanel> createState() => _StickersPanelState();
}

class _StickersPanelState extends State<StickersPanel> {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final activity = widget.facts.activity;
    final labels = labelsFor(activity, widget.history);
    Widget tile(ExtraKind kind, String value, String name) => _Tile(
          label: name,
          badge: ItemBadge(
            itemId: extraNewId(kind, value),
            pro: !widget.isPro && !extraIsFree(kind, value),
            // A new Pro item says both, or it looks free until tapped.
            both: true,
          ),
          onTap: () => widget.onAdd(kind, value),
          child: ExtraStickerView(
            kind: kind,
            value: value,
            facts: widget.facts,
          ),
        );

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: SidePanel.of(context)
            ? double.infinity
            : MediaQuery.sizeOf(context).height * 0.42,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Text(
                    widget.data ? l10n.stickersYourData : l10n.editorStickers,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const Spacer(),
                  PanelClose(onClose: widget.onClose),
                ],
              ),
            ),
            if (widget.data) ...[
              const SizedBox(height: AppSpacing.sm),
              if (_dataTiles(context, tile) case final tiles
                  when tiles.isNotEmpty)
                _Row(children: tiles)
              // Nothing at all to add (calories as food counts).
              else if ((activity.calories ?? 0) <= 0)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  child: Text(
                    l10n.stickersNoData,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              if (activity.calories case final kcal? when kcal > 0) ...[
                _Section(
                  title: l10n.foodSection,
                  badge: ItemBadge(itemId: extraNewId(ExtraKind.food, '')),
                ),
                _FoodRow(
                  isPro: widget.isPro,
                  onSurprise: () => widget.onAdd(
                    ExtraKind.food,
                    surpriseFood(
                      kcal,
                      Food.values.where((f) => widget.isPro || f.free),
                    ).name,
                  ),
                  onPick: (food) => widget.onAdd(ExtraKind.food, food.name),
                ),
              ],
            ] else ...[
              _Section(title: l10n.textYourText),
              _WriteField(onTap: widget.onWrite),
              _Section(title: l10n.stickersForActivity),
              _Row(
                children: [
                  for (final label in labels)
                    tile(
                      ExtraKind.label,
                      labelValue(label),
                      labelText(l10n, label),
                    ),
                  tile(ExtraKind.time, '', l10n.stickersTime),
                  if ((activity.calories ?? 0) > 0)
                    tile(ExtraKind.calories, '', l10n.stickersCalories),
                  tile(ExtraKind.weekday, '', l10n.stickersWeekday),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

extension on _StickersPanelState {
  /// Shoe, route styles, charts and splits: only what this activity
  /// has. A Strava shoe without the gear permission offers to reconnect.
  List<Widget> _dataTiles(
    BuildContext context,
    Widget Function(ExtraKind kind, String value, String name) tile,
  ) {
    final l10n = context.l10n;
    final activity = widget.facts.activity;
    final gearId = activity.gearId;
    return [
      if (widget.facts.gear != null)
        tile(ExtraKind.shoe, '', widget.facts.gear!.name)
      else if (gearId != null &&
          !gearId.startsWith('manual:') &&
          !widget.canReadGear)
        _ReconnectTile(
          label: l10n.stickersReconnect,
          onTap: widget.onReconnect,
        ),
      if (widget.facts.routeTooShort)
        SizedBox(
          width: 220,
          child: Center(
            child: Text(
              l10n.routeTooShort,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 5,
            ),
          ),
        ),
      if (widget.facts.hasRoute)
        for (final style in RouteStyle.values)
          tile(ExtraKind.route, style.name, routeStyleName(l10n, style)),
      if (widget.facts.charts.heartRate != null)
        tile(ExtraKind.heartRate, '', l10n.chartHeartRate),
      if (widget.facts.charts.pace != null)
        tile(ExtraKind.pace, '', l10n.chartPace),
      if (widget.facts.charts.elevation != null)
        tile(ExtraKind.elevation, '', l10n.chartElevation),
      if (activity.splitsJson != null) ...[
        tile(ExtraKind.splits, '', l10n.chartSplits),
        tile(ExtraKind.splits, splitBars, l10n.chartSplitBars),
      ],
    ];
  }
}

String routeStyleName(AppLocalizations l10n, RouteStyle style) =>
    switch (style) {
      RouteStyle.neon => l10n.routeNeon,
      RouteStyle.glow => l10n.routeGlow,
      RouteStyle.dotted => l10n.routeDotted,
    };

class _ReconnectTile extends StatelessWidget {
  const _ReconnectTile({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: AppColors.neutral20,
      borderRadius: BorderRadius.circular(AppRadius.thumb),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: SizedBox(
          width: 160,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                const Icon(AppIcons.run, size: 22),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                    maxLines: 3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, this.badge});

  final String title;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall,
          ),
          if (badge != null) ...[
            const SizedBox(width: AppSpacing.sm),
            badge!,
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (SidePanel.of(context)) {
      return _SideGrid(height: 92, children: children);
    }
    return SizedBox(
      height: 92,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        children: [
          for (final child in children)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: child,
            ),
        ],
      ),
    );
  }
}

/// The same tiles three across, on an open Duo.
class _SideGrid extends StatelessWidget {
  const _SideGrid({required this.height, required this.children});

  final double height;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: AppSpacing.sm,
          mainAxisSpacing: AppSpacing.sm,
          mainAxisExtent: height,
        ),
        children: children,
      );
}

/// A sticker preview, drawn by the real renderer and scaled down.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.onTap,
    required this.badge,
    required this.child,
  });

  final String label;
  final VoidCallback onTap;

  /// NEW, PRO or nothing, in the corner.
  final Widget badge;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.neutral20,
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.thumb),
          child: SizedBox(
            width: 120,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: FittedBox(child: child),
                ),
                Positioned(top: 4, right: 4, child: badge),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Aa  Type your own…  Add": a tap anywhere opens the typing screen.
class _WriteField extends StatelessWidget {
  const _WriteField({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Material(
        color: AppColors.neutral20,
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.thumb),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Text(
                    'Aa',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    l10n.textTypeYourOwn,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Text(
                      l10n.textAdd,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Calories as food: Surprise me, then each food as an icon to pick.
class _FoodRow extends StatelessWidget {
  const _FoodRow({
    required this.isPro,
    required this.onSurprise,
    required this.onPick,
  });

  final bool isPro;
  final VoidCallback onSurprise;
  final ValueChanged<Food> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tiles = [
      _IconTile(
        icon: AppIcons.surprise,
        label: l10n.foodSurprise,
        onTap: onSurprise,
      ),
      for (final food in Food.values)
        _IconTile(
          icon: food.icon,
          label: foodName(l10n, food),
          badge: !isPro && !food.free ? const ProBadge() : null,
          onTap: () => onPick(food),
        ),
    ];
    if (SidePanel.of(context)) return _SideGrid(height: 96, children: tiles);
    return SizedBox(
      height: 96,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        children: [
          for (final tile in tiles)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: tile,
            ),
        ],
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.neutral20,
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.thumb),
          child: SizedBox(
            width: 96,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, size: 32),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          label,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (badge != null) Positioned(top: 4, right: 4, child: badge!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
