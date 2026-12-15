import 'package:flutter/foundation.dart';
import 'package:run4share/app/material.dart';

/// How a window is laid out (iPhone Duo design, Dec 2026,
/// `design/iphone-duo/`). It comes from the window's size, never from the
/// phone's model, so a screen changes as the phone opens, closes or turns.
enum WindowShape {
  /// An ordinary phone: bars on top and at the bottom.
  phone,

  /// iPhone Duo closed: short and wide, so the controls go down the side.
  closed,

  /// iPhone Duo open and wide: two halves that meet at the fold, and the
  /// controls down the side.
  wide,

  /// iPhone Duo open and tall: bars as on a phone, with room for more.
  tall;

  /// The controls are down the side (SideRail), not in bars.
  bool get hasRail => this == closed || this == wide;

  bool get isWide => this == wide;
  bool get isTall => this == tall;
}

/// Only iPhones for now; Android's foldables come later (Francisco, 15 Dec
/// 2026).
WindowShape windowShapeFor(Size size, TargetPlatform platform) {
  if (platform != TargetPlatform.iOS || size.isEmpty) return WindowShape.phone;
  if (size.width > size.height) {
    return size.width >= 700 && size.height >= 500
        ? WindowShape.wide
        : WindowShape.phone;
  }
  if (size.width >= 600) return WindowShape.tall;
  // The widest ordinary iPhone (SE) is 0.56; the closed Duo is 0.69.
  return size.width / size.height > 0.62
      ? WindowShape.closed
      : WindowShape.phone;
}

extension WindowShapeContext on BuildContext {
  WindowShape get windowShape =>
      windowShapeFor(MediaQuery.sizeOf(this), defaultTargetPlatform);
}
