import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/tab_scroll.dart';
import 'package:run4share/app/window_shape.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/l10n/l10n.dart';
import 'package:run4share/shared/widgets/side_rail.dart';

/// Bottom navigation with the Activities and My Creations tabs, and Create
/// between them: not a tab, it opens the Create screen (Francisco, 11 Dec
/// 2026).
///
/// Tapping the tab you're on scrolls it back to the top. On iPhone the
/// status bar does the same: the Scaffold scrolls its primary scroll
/// controller, which here is the open tab's.
class AppShell extends ConsumerWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  /// Create's place in the bar, between the two tabs.
  static const _create = 1;

  /// How far the round button stands above the bar.
  static const _above = 18.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scroll = ref.watch(tabScrollProvider);
    final colours = Theme.of(context).colorScheme;
    void create() => openCreate(context, ref);
    void open(int index) {
      if (index == shell.currentIndex &&
          scroll.toTop(
            index,
            animate: !MediaQuery.disableAnimationsOf(context),
          )) {
        ref.track(AnalyticsEvent.scrollToTop, {'tab': index});
      }
      shell.goBranch(index, initialLocation: index == shell.currentIndex);
    }

    final rail = context.windowShape.hasRail;

    // The tabs have no AppBar to set this, so coming back from a dark
    // screen left white status-bar icons on the light page.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: PrimaryScrollController(
        controller: scroll.of(shell.currentIndex),
        child: rail
            ? RailScaffold(
                top: const [RailSettings()],
                bottom: [RailTabs(current: shell.currentIndex, onTab: open)],
                body: PrimaryScrollController.none(child: shell),
              )
            : Scaffold(
                // The tabs' lists use their own controllers; nothing inside
                // should pick up the one above (both tabs stay built).
                body: PrimaryScrollController.none(child: shell),
                floatingActionButtonLocation: const _OnBar(_above),
                floatingActionButton: ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 56,
                    child: FloatingActionButton(
                      onPressed: create,
                      elevation: 0,
                      highlightElevation: 0,
                      backgroundColor: colours.primary,
                      foregroundColor: colours.onPrimary,
                      shape: CircleBorder(
                        side: BorderSide(
                          color: colours.surfaceContainerLowest,
                          width: 4,
                        ),
                      ),
                      child: const Icon(AppIcons.plus, size: 26),
                    ),
                  ),
                ),
                bottomNavigationBar: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  child: NavigationBar(
                    selectedIndex: shell.currentIndex < _create
                        ? 0
                        : shell.currentIndex + 1,
                    onDestinationSelected: (place) {
                      if (place == _create) return create();
                      open(place < _create ? place : place - 1);
                    },
                    destinations: [
                      NavigationDestination(
                        icon: const Icon(AppIcons.pulse),
                        label: l10n.navActivities,
                      ),
                      // The round button above stands where its icon would.
                      NavigationDestination(
                        icon: const SizedBox(width: 24, height: 24),
                        label: l10n.createTitle,
                      ),
                      NavigationDestination(
                        icon: const Icon(AppIcons.grid),
                        label: l10n.navCreations,
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

/// Centred, its top [above] points over the bottom bar's edge.
class _OnBar extends FloatingActionButtonLocation {
  const _OnBar(this.above);

  final double above;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) => Offset(
        (geometry.scaffoldSize.width -
                geometry.floatingActionButtonSize.width) /
            2,
        geometry.contentBottom - above,
      );
}
