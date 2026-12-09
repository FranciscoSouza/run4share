import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/tab_scroll.dart';
import 'package:run4share/features/analytics/analytics.dart';
import 'package:run4share/l10n/l10n.dart';

/// Bottom navigation with the Activities and My Creations tabs.
///
/// Tapping the tab you're on scrolls it back to the top. On iPhone the
/// status bar does the same: the Scaffold scrolls its primary scroll
/// controller, which here is the open tab's.
class AppShell extends ConsumerWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scroll = ref.watch(tabScrollProvider);
    // The tabs have no AppBar to set this, so coming back from a dark
    // screen left white status-bar icons on the light page.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: PrimaryScrollController(
        controller: scroll.of(shell.currentIndex),
        child: Scaffold(
          // The tabs' lists use their own controllers; nothing inside should
          // pick up the one above (both tabs stay built).
          body: PrimaryScrollController.none(child: shell),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ),
            child: NavigationBar(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: (index) {
                if (index == shell.currentIndex &&
                    scroll.toTop(
                      index,
                      animate: !MediaQuery.disableAnimationsOf(context),
                    )) {
                  ref.track(AnalyticsEvent.scrollToTop, {'tab': index});
                }
                shell.goBranch(
                  index,
                  initialLocation: index == shell.currentIndex,
                );
              },
              destinations: [
                NavigationDestination(
                  icon: const Icon(AppIcons.pulse),
                  label: l10n.navActivities,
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
