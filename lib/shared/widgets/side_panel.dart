import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';

/// Around a tool's panel that has the half of an open Duo to itself: its
/// rows become grids and, since it never covers the picture, it has no
/// button to close it.
class SidePanel extends InheritedWidget {
  const SidePanel({required super.child, super.key});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SidePanel>() != null;

  @override
  bool updateShouldNotify(SidePanel oldWidget) => false;
}

/// The arrow that closes a panel under the picture.
class PanelClose extends StatelessWidget {
  const PanelClose({required this.onClose, this.label, super.key});

  final VoidCallback onClose;
  final String? label;

  @override
  Widget build(BuildContext context) {
    if (SidePanel.of(context)) return const SizedBox(height: 48);
    return IconButton(
      icon: const Icon(AppIcons.down),
      tooltip: label ?? MaterialLocalizations.of(context).closeButtonTooltip,
      onPressed: onClose,
    );
  }
}
