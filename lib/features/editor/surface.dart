import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:run4share/app/material.dart';
import 'package:run4share/features/create/creation_draft.dart';

/// Multiplying a picture by a grey is the same as laying black over it,
/// partly see-through; screening with a grey, the same with white. So the
/// paint is plain transparency: it looks the same in the editor, on a saved
/// image and laid over a video by either phone.
const Map<SurfaceLook, double> _strength = {
  SurfaceLook.painted: 0.78,
  SurfaceLook.light: 0.76,
};

/// Paint soaks in a little at the edges (canvas units).
const _softness = 1.6;

/// The colour a sticker is drawn in before [onSurface]: white for paint,
/// whose parts are told apart by how light they are.
StickerColour? surfaceColour(StickerSurface surface, StickerColour? own) =>
    surface.look == SurfaceLook.sticker ? own : StickerColour.white;

/// [child], drawn in [surfaceColour], as [look] puts it on the picture. Its
/// light parts become paint; shadows and dark text on a fill are left bare,
/// as through a stencil.
Widget onSurface(SurfaceLook look, Widget child) {
  final strength = _strength[look];
  if (strength == null) return child;
  final ink = look == SurfaceLook.light ? 255.0 : 0.0;
  return ImageFiltered(
    imageFilter: ui.ImageFilter.blur(
      sigmaX: _softness,
      sigmaY: _softness,
      tileMode: TileMode.decal,
    ),
    child: ColorFiltered(
      // Opacity = strength x (opacity + lightness - 1).
      colorFilter: ColorFilter.matrix([
        ...[0, 0, 0, 0, ink],
        ...[0, 0, 0, 0, ink],
        ...[0, 0, 0, 0, ink],
        ...[
          0.2126 * strength,
          0.7152 * strength,
          0.0722 * strength,
          strength,
          -255 * strength,
        ],
      ]),
      child: child,
    ),
  );
}

/// Rotation, then the surface's two angles, about the sticker's centre.
Matrix4 placementMatrix(StickerPlacement placement) {
  final tilt = math.tan(placement.surface.tilt * math.pi / 180);
  final turn = math.tan(placement.surface.turn * math.pi / 180);
  // Columns: where a step right goes, and where a step down goes.
  final skew = Matrix4.identity()
    ..setEntry(1, 0, tilt)
    ..setEntry(0, 1, -turn)
    ..setEntry(1, 1, 1 - tilt * turn);
  return Matrix4.rotationZ(placement.rotation)..multiply(skew);
}
