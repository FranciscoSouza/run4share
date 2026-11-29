import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:run4share/app/material.dart';

/// The tabs' indexes in the bottom navigation.
const activitiesTab = 0;
const creationsTab = 1;

/// One scroll controller per tab, so tapping the tab again (and, on iPhone,
/// the status bar) can bring that tab's list back to the top.
class TabScroll {
  final List<ScrollController> _controllers = [
    ScrollController(),
    ScrollController(),
  ];

  ScrollController of(int tab) => _controllers[tab];

  /// Scrolls [tab] to the top. From far down it first jumps to about two
  /// screens from the top, so the animation doesn't build every row on the
  /// way. Returns false when there's nothing to scroll.
  bool toTop(int tab, {bool animate = true}) {
    final controller = _controllers[tab];
    if (!controller.hasClients) return false;
    final position = controller.position;
    if (position.pixels <= position.minScrollExtent) return false;
    if (!animate) {
      controller.jumpTo(position.minScrollExtent);
      return true;
    }
    final near = position.viewportDimension * 2;
    if (position.pixels > near * 2) controller.jumpTo(near);
    controller.animateTo(
      position.minScrollExtent,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
    );
    return true;
  }

  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
  }
}

final tabScrollProvider = Provider<TabScroll>((ref) {
  final scroll = TabScroll();
  ref.onDispose(scroll.dispose);
  return scroll;
});
