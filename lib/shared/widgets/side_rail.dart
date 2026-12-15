import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/router.dart';
import 'package:run4share/app/tab_scroll.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/app/theme/app_text.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/l10n/l10n.dart';

/// The controls down the trailing side, where a closed or open wide iPhone
/// Duo has them: [top] under the camera, [bottom] by the thumb.
class SideRail extends StatelessWidget {
  const SideRail({this.top = const [], this.bottom = const [], super.key});

  static const _width = 76.0;

  /// The strip iOS keeps for the clock and the camera is the rail's (84 pt
  /// on an iPhone Duo, whichever side it's on).
  static double widthIn(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return math.max(_width, math.max(inset.left, inset.right));
  }

  /// How far down that strip the camera, the clock and the battery reach;
  /// iOS gives only the strip's width.
  static double _statusHeight(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    if (math.max(inset.left, inset.right) < 40) return inset.top + 16;
    return context.windowShape.isWide ? 108 : 162;
  }

  final List<Widget> top;
  final List<Widget> bottom;

  @override
  Widget build(BuildContext context) {
    final colours = Theme.of(context).colorScheme;
    final above = _statusHeight(context);
    const below = 14.0;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colours.surface,
          border: Border.symmetric(
            vertical: BorderSide(color: colours.outlineVariant),
          ),
        ),
        child: SizedBox(
          width: widthIn(context),
          // Labels this small stay readable but can't grow past the rail.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                padding: EdgeInsets.only(
                  top: above,
                  bottom: below,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, box.maxHeight - above - below),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(children: top),
                      if (top.isNotEmpty && bottom.isNotEmpty)
                        const SizedBox(height: 12),
                      Column(children: bottom),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One control of a [SideRail].
class RailButton extends StatelessWidget {
  const RailButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.primary = false,
    this.showLabel = true,
    this.isNew = false,
    super.key,
  });

  final IconData icon;
  final String label;

  /// Null: greyed.
  final VoidCallback? onTap;
  final bool selected;

  /// The round blue one (Create, Share).
  final bool primary;
  final bool showLabel;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final colours = Theme.of(context).colorScheme;
    final dark = colours.brightness == Brightness.dark;
    final enabled = onTap != null;
    final ink = !enabled
        ? colours.onSurface.withValues(alpha: 0.38)
        : selected && !dark
            ? AppColors.primary40
            : colours.onSurface;
    final Widget mark = primary
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: enabled ? colours.primary : colours.surfaceContainerHigh,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(
              dimension: 48,
              child: Icon(icon, size: 24, color: colours.onPrimary),
            ),
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              color: !selected
                  ? null
                  : dark
                      ? colours.surfaceContainerHigh
                      : colours.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: SizedBox(
              width: 46,
              height: 30,
              child: Icon(icon, size: 24, color: ink),
            ),
          );
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: InkResponse(
          onTap: onTap,
          radius: 34,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      mark,
                      if (isNew)
                        // A dot: the word would cover the label above.
                        const Positioned(
                          right: 2,
                          top: 0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.primary60,
                              shape: BoxShape.circle,
                            ),
                            child: SizedBox.square(dimension: 9),
                          ),
                        ),
                    ],
                  ),
                  if (showLabel) ...[
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: AppText.secondary.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back, for a [SideRail]'s top.
class RailBack extends StatelessWidget {
  const RailBack({this.close = false, this.showLabel = true, super.key});

  /// A cross instead: the screen opened over everything (Create).
  final bool close;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final words = MaterialLocalizations.of(context);
    return RailButton(
      icon: close ? AppIcons.close : AppIcons.back,
      label: close ? words.closeButtonLabel : words.backButtonTooltip,
      showLabel: showLabel,
      onTap: () => context.pop(),
    );
  }
}

/// Settings, for the tabs' rail.
class RailSettings extends StatelessWidget {
  const RailSettings({super.key});

  @override
  Widget build(BuildContext context) => RailButton(
        icon: AppIcons.gear,
        label: context.l10n.settingsTooltip,
        onTap: () => context.push(AppRoutes.settings),
      );
}

/// Opens Create, from the tab bar or the rail.
void openCreate(BuildContext context, WidgetRef ref) {
  ref.track(AnalyticsEvent.createOpen, {'from': 'tab'});
  unawaited(context.push(AppRoutes.create()));
}

/// Activities, Create and My Creations, for a [SideRail]'s bottom. On a
/// screen above the tabs ([onTab] null) they leave it.
class RailTabs extends ConsumerWidget {
  const RailTabs({this.current, this.onTab, this.creating = false, super.key});

  final int? current;
  final ValueChanged<int>? onTab;

  /// On Create itself: its button does nothing.
  final bool creating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final onTab = this.onTab ??
        (tab) => context.go(
              tab == creationsTab ? AppRoutes.creations : AppRoutes.activities,
            );
    return Column(
      children: [
        RailButton(
          icon: AppIcons.pulse,
          label: l10n.navActivities,
          selected: current == activitiesTab,
          onTap: () => onTab(activitiesTab),
        ),
        const SizedBox(height: 4),
        RailButton(
          icon: AppIcons.plus,
          label: l10n.createTitle,
          primary: true,
          onTap: creating ? () {} : () => openCreate(context, ref),
        ),
        const SizedBox(height: 4),
        RailButton(
          icon: AppIcons.grid,
          label: l10n.navCreations,
          selected: current == creationsTab,
          onTap: () => onTab(creationsTab),
        ),
      ],
    );
  }
}

/// A screen with its controls in a [SideRail].
class RailScaffold extends StatelessWidget {
  const RailScaffold({
    required this.body,
    this.top = const [],
    this.bottom = const [],
    super.key,
  });

  final Widget body;
  final List<Widget> top;
  final List<Widget> bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
        // The rail is the page's end: what's inside has no edge there. No
        // AppBar sets the status bar's icons, so this does.
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: Theme.of(context).brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Builder(
            builder: (context) {
              final inset = MediaQuery.paddingOf(context);
              final onLeft = inset.left > inset.right;
              final rail = SideRail(top: top, bottom: bottom);
              return _RailSide(
                before: onLeft ? SideRail.widthIn(context) : 0,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (onLeft) rail,
                    Expanded(
                      child: MediaQuery.removePadding(
                        context: context,
                        removeLeft: onLeft,
                        removeRight: !onLeft,
                        child: body,
                      ),
                    ),
                    if (!onLeft) rail,
                  ],
                ),
              );
            },
          ),
        ),
      );
}

/// How much of the window is before a rail screen's body.
class _RailSide extends InheritedWidget {
  const _RailSide({required this.before, required super.child});

  final double before;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RailSide>()?.before ?? 0;

  @override
  bool updateShouldNotify(_RailSide old) => old.before != before;
}

/// The open Duo's two halves. They meet at the fold, the middle of the
/// window, so nothing lies across it.
class TwoPanes extends StatelessWidget {
  const TwoPanes({required this.left, required this.right, super.key});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    final colours = Theme.of(context).colorScheme;
    final dark = colours.brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: MediaQuery.sizeOf(context).width / 2 - _RailSide.of(context),
          child: MediaQuery.removePadding(
            context: context,
            removeRight: true,
            child: left,
          ),
        ),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark
                  ? colours.surfaceContainer
                  : colours.surfaceContainerLowest,
              border: BorderDirectional(
                start: BorderSide(color: colours.outlineVariant),
              ),
            ),
            child: MediaQuery.removePadding(
              context: context,
              removeLeft: true,
              child: Material(type: MaterialType.transparency, child: right),
            ),
          ),
        ),
      ],
    );
  }
}

/// A page made for a phone's width, in the middle of an open Duo rather
/// than stretched across it. Elsewhere it's the page itself.
class PhoneWidth extends StatelessWidget {
  const PhoneWidth({required this.child, this.colour, super.key});

  static const maxWidth = 600.0;

  final Widget child;

  /// Beside the page; the theme's own when null.
  final Color? colour;

  @override
  Widget build(BuildContext context) {
    final shape = context.windowShape;
    if (shape == WindowShape.phone) return child;
    final inset = MediaQuery.paddingOf(context);
    return ColoredBox(
      color: colour ?? Theme.of(context).colorScheme.surface,
      child: Padding(
        // The clock and the camera have this strip.
        padding: EdgeInsets.only(left: inset.left, right: inset.right),
        child: MediaQuery.removePadding(
          context: context,
          removeLeft: true,
          removeRight: true,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
