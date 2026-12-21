import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/rendering.dart';
import 'package:run4share/app/app_icons.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/app/theme/app_colors.dart';
import 'package:run4share/features/create/creation_draft.dart';
import 'package:run4share/features/depth/cut_out.dart';
import 'package:run4share/features/depth/depth.dart';
import 'package:run4share/features/editor/alignment_guides.dart';
import 'package:run4share/features/editor/photo_effect.dart';
import 'package:run4share/features/editor/sticker_data.dart';
import 'package:run4share/features/editor/sticker_theme.dart';
import 'package:run4share/features/editor/sticker_view.dart';
import 'package:run4share/features/editor/surface.dart';
import 'package:run4share/shared/widgets/logo.dart';

/// Rotations this close to straight snap to straight.
const double _snapAngle = 3 * math.pi / 180;

double snapRotation(double radians) =>
    isStraight(radians) ? _nearestQuarter(radians) : radians;

/// Within the snap of 0°, 90°, 180° or 270°.
bool isStraight(double radians) =>
    (radians - _nearestQuarter(radians)).abs() < _snapAngle;

double _nearestQuarter(double radians) {
  const quarter = math.pi / 2;
  return (radians / quarter).round() * quarter;
}

/// ID of the theme sticker among the canvas items.
const themeItemId = 'theme';

/// The sticker's style tools, opened from its handles.
enum StickerTool { textColour, surface, layer }

/// One movable thing on the canvas: the theme sticker or an extra one.
/// [child] is drawn at canvas units, in `surfaceColour`.
@immutable
class CanvasItem {
  const CanvasItem({
    required this.id,
    required this.child,
    required this.placement,
    this.loops = false,
  });

  final Object id;
  final Widget child;
  final StickerPlacement placement;

  /// A route: passing through, its lower half comes in front, so it goes
  /// round the person. Others bring their left half.
  final bool loops;

  /// The part of the canvas where the person stands in front of it, as
  /// fractions; null: nowhere.
  Rect? get behind => switch (placement.layer) {
        StickerLayer.front => null,
        StickerLayer.behind => Masked.whole,
        StickerLayer.through => loops
            ? Rect.fromLTRB(0, 0, 1, placement.center.dy)
            : Rect.fromLTRB(placement.center.dx, 0, 1, 1),
      };
}

/// Accessibility labels for the sticker handles.
@immutable
class HandleLabels {
  const HandleLabels({
    this.rotate = 'Rotate',
    this.resize = 'Resize',
    this.remove = 'Remove',
    this.textColour = 'Text colour',
    this.surface = 'Surface',
    this.layer = 'Layer',
  });

  final String rotate;
  final String resize;
  final String remove;
  final String textColour;
  final String surface;
  final String layer;
}

/// The image being made: background, the theme sticker, extra stickers and
/// the watermark, laid out in canvas units ([canvasUnits] wide) and scaled
/// to whatever size it is given. The same widget draws the editor,
/// thumbnails and the export, so they cannot differ.
class StoryCanvas extends StatefulWidget {
  const StoryCanvas({
    required this.format,
    required this.background,
    this.theme,
    this.data,
    this.placement,
    this.style = const StickerStyle(),
    this.themeOpacity = 1,
    this.extras = const [],
    this.foreground,
    this.effect = PhotoEffect.none,
    this.cutOut,
    this.colourPop = false,
    this.layers = false,
    this.watermark = true,
    this.editable = false,
    this.selected,
    this.onSelect,
    this.onDoubleTap,
    this.onPlacement,
    this.onRemove,
    this.onTool,
    this.activeTool,
    this.handleLabels = const HandleLabels(),
    this.oneHandle = false,
    super.key,
  });

  final ShareFormat format;
  final Widget background;

  /// Applied to [background] only; stickers keep their colours.
  final PhotoEffect effect;

  /// The person in the photo, for stickers that stand behind them and for
  /// [colourPop]; null: every sticker is in front.
  final ui.Image? cutOut;

  /// The person keeps their colours; the rest takes [effect], or black
  /// and white without one.
  final bool colourPop;

  /// The selected sticker has a Layer handle.
  final bool layers;
  final StickerTheme? theme;
  final StickerData? data;

  /// The theme sticker's placement; null hides it.
  final StickerPlacement? placement;
  final StickerStyle style;

  /// Below 1 while the theme sticker is still appearing (Motion).
  final double themeOpacity;

  /// Extra stickers, above the theme sticker.
  final List<CanvasItem> extras;

  /// Drawn over the stickers, under the watermark; never touched.
  final Widget? foreground;
  final bool watermark;

  /// Gestures and handles (the editor); off for thumbnails and export.
  final bool editable;

  /// The selected item's ID ([themeItemId] or an extra's), or null.
  final Object? selected;
  final ValueChanged<Object?>? onSelect;

  /// A double tap on an item (a person's text opens for editing).
  final ValueChanged<Object>? onDoubleTap;
  final void Function(Object id, StickerPlacement placement)? onPlacement;
  final ValueChanged<Object>? onRemove;
  final void Function(Object id, StickerTool tool)? onTool;

  /// The open style panel, to highlight its handle.
  final StickerTool? activeTool;
  final HandleLabels handleLabels;

  /// Just one handle, which sizes and turns: the other controls are beside
  /// the picture (an open Duo).
  final bool oneHandle;

  @override
  State<StoryCanvas> createState() => _StoryCanvasState();
}

class _StoryCanvasState extends State<StoryCanvas> {
  final GlobalKey _canvasKey = GlobalKey();

  /// Each item's size in canvas units, measured after layout.
  final Map<Object, Size> _sizes = {};

  Object? _active;
  StickerPlacement? _start;
  Offset? _startFocal;
  double _startAngle = 0;
  double _startDistance = 1;

  /// While a sticker is dragged: the lines it is on (and the safe
  /// margins). Null otherwise.
  Snap? _snap;

  /// Whether the active item is turned straight (for the rotation tap).
  bool _straight = true;

  /// The last tap, to tell a double tap without delaying single ones (a
  /// GestureDetector's onDoubleTap holds every tap back).
  ({Object id, DateTime at})? _lastTap;

  void _onTap(Object id) {
    widget.onSelect?.call(id);
    final now = DateTime.now();
    final last = _lastTap;
    if (last != null &&
        last.id == id &&
        now.difference(last.at) < kDoubleTapTimeout) {
      _lastTap = null;
      widget.onDoubleTap?.call(id);
    } else {
      _lastTap = (id: id, at: now);
    }
  }

  List<CanvasItem> get _items {
    final theme = widget.theme;
    final data = widget.data;
    final placement = widget.placement;
    return [
      if (theme != null && data != null && placement != null)
        CanvasItem(
          id: themeItemId,
          child: Opacity(
            opacity: widget.themeOpacity,
            child: StickerView(
              theme: theme,
              data: data,
              // Paint has one colour and no backing.
              style: placement.surface.look == SurfaceLook.sticker
                  ? widget.style
                  : const StickerStyle(colour: StickerColour.white),
            ),
          ),
          placement: placement,
        ),
      ...widget.extras,
    ];
  }

  Offset _toGlobal(Offset local) {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    return box?.localToGlobal(local) ?? local;
  }

  void _emit(Object id, StickerPlacement placement) =>
      widget.onPlacement?.call(id, placement);

  // Dragging and pinching an item itself.
  void _onScaleStart(CanvasItem item, ScaleStartDetails details) {
    _active = item.id;
    _start = item.placement;
    _straight = isStraight(item.placement.rotation);
    _startFocal = details.focalPoint;
    widget.onSelect?.call(item.id);
  }

  void _onScaleUpdate(ScaleUpdateDetails details, Size canvas) {
    final id = _active;
    final start = _start;
    final focal = _startFocal;
    if (id == null || start == null || focal == null) return;
    final delta = details.focalPoint - focal;
    final raw = start.center +
        Offset(delta.dx / canvas.width, delta.dy / canvas.height);
    final scale = (start.scale * details.scale).clamp(
      StickerPlacement.minScale,
      StickerPlacement.maxScale,
    );
    final snap = _snapFor(
      id,
      Offset(raw.dx.clamp(0, 1), raw.dy.clamp(0, 1)),
      scale,
      start.rotation,
      canvas,
    );
    final previous = _snap;
    // A tap each time a part of the sticker lands on a line.
    final landed = (snap.vertical != null &&
            (snap.vertical != previous?.vertical ||
                snap.verticalAnchor != previous?.verticalAnchor)) ||
        (snap.horizontal != null &&
            (snap.horizontal != previous?.horizontal ||
                snap.horizontalAnchor != previous?.horizontalAnchor));
    if (landed) unawaited(guideTap());
    setState(() => _snap = snap);
    final center = snap.center;
    _emit(
      id,
      start.copyWith(
        center: Offset(center.dx.clamp(0, 1), center.dy.clamp(0, 1)),
        scale: scale,
        rotation: details.pointerCount > 1
            ? _turn(start.rotation + details.rotation)
            : start.rotation,
      ),
    );
  }

  /// [raw] snapped straight, with a tap when it becomes straight (the
  /// approved guides: rotation snaps with the same tap).
  double _turn(double raw) {
    final straight = isStraight(raw);
    if (straight && !_straight) unawaited(guideTap());
    _straight = straight;
    return snapRotation(raw);
  }

  void _onScaleEnd() {
    if (_snap != null) setState(() => _snap = null);
  }

  /// A box in canvas fractions for the item with its centre at [center].
  Rect? _boxOf(Object id, Offset center, double scale, double rotation) {
    final measured = _sizes[id];
    if (measured == null) return null;
    // Turned in canvas units (canvasUnits wide, canvasUnits / ratio high),
    // then made fractions.
    final half = rotatedHalf(
      measured.width * scale,
      measured.height * scale,
      rotation,
    );
    return Rect.fromCenter(
      center: center,
      width: half.width * 2 / canvasUnits,
      height: half.height * 2 * widget.format.ratio / canvasUnits,
    );
  }

  Snap _snapFor(
    Object id,
    Offset raw,
    double scale,
    double rotation,
    Size canvas,
  ) {
    final box = _boxOf(id, raw, scale, rotation);
    if (box == null) return Snap(raw);
    final others = [
      for (final item in _items)
        if (item.id != id)
          if (_boxOf(
            item.id,
            item.placement.center,
            item.placement.scale,
            item.placement.rotation,
          )
              case final r?)
            r,
    ];
    return snapPosition(
      raw: raw,
      half: Size(box.width / 2, box.height / 2),
      others: others,
      canvas: canvas,
      previous: _snap,
    );
  }

  // The rotate and resize handles turn and size around the centre.
  void _onHandleStart(
    CanvasItem item,
    DragStartDetails details,
    Offset centerLocal,
  ) {
    _active = item.id;
    _start = item.placement;
    _straight = isStraight(item.placement.rotation);
    final v = details.globalPosition - _toGlobal(centerLocal);
    _startAngle = v.direction;
    _startDistance = math.max(v.distance, 1);
  }

  void _onRotate(DragUpdateDetails details, Offset centerLocal) {
    final id = _active;
    final start = _start;
    if (id == null || start == null) return;
    final v = details.globalPosition - _toGlobal(centerLocal);
    _emit(
      id,
      start.copyWith(
        rotation: _turn(start.rotation + v.direction - _startAngle),
      ),
    );
  }

  void _onResize(DragUpdateDetails details, Offset centerLocal) {
    final id = _active;
    final start = _start;
    if (id == null || start == null) return;
    final v = details.globalPosition - _toGlobal(centerLocal);
    _emit(
      id,
      start.copyWith(
        scale: (start.scale * v.distance / _startDistance).clamp(
          StickerPlacement.minScale,
          StickerPlacement.maxScale,
        ),
      ),
    );
  }

  void _onResizeAndTurn(DragUpdateDetails details, Offset centerLocal) {
    final id = _active;
    final start = _start;
    if (id == null || start == null) return;
    final v = details.globalPosition - _toGlobal(centerLocal);
    _emit(
      id,
      start.copyWith(
        scale: (start.scale * v.distance / _startDistance).clamp(
          StickerPlacement.minScale,
          StickerPlacement.maxScale,
        ),
        rotation: _turn(start.rotation + v.direction - _startAngle),
      ),
    );
  }

  Offset _centerOf(CanvasItem item, Size size) => Offset(
        item.placement.center.dx * size.width,
        item.placement.center.dy * size.height,
      );

  Widget _positioned(CanvasItem item, Size size, double k) {
    Widget child = _MeasureSize(
      // Reported after layout: a thumbnail scrolled out of a carousel may
      // be gone by then.
      onSize: (s) {
        if (mounted && _sizes[item.id] != s) {
          setState(() => _sizes[item.id] = s);
        }
      },
      child: onSurface(item.placement.surface.look, item.child),
    );
    if (widget.editable) {
      child = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onTap(item.id),
        onScaleStart: (d) => _onScaleStart(item, d),
        onScaleUpdate: (d) => _onScaleUpdate(d, size),
        onScaleEnd: (_) => _onScaleEnd(),
        child: child,
      );
    }
    final center = _centerOf(item, size);
    final behind = widget.cutOut == null ? null : item.behind;
    final placed = Positioned(
      key: behind == null ? ValueKey(item.id) : null,
      left: center.dx,
      top: center.dy,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: Transform(
          alignment: Alignment.center,
          transform: placementMatrix(item.placement),
          child: Transform.scale(
            scale: k * item.placement.scale,
            child: child,
          ),
        ),
      ),
    );
    if (behind == null) return placed;
    return Positioned.fill(
      key: ValueKey(item.id),
      child: Masked(
        mask: widget.cutOut!,
        region: behind,
        child: Stack(children: [placed]),
      ),
    );
  }

  Widget _background() {
    final mask = widget.cutOut;
    if (mask == null || !widget.colourPop) {
      return withPhotoEffect(widget.effect, widget.background);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        withPhotoEffect(popEffect(widget.effect), widget.background),
        Masked(mask: mask, keep: true, child: widget.background),
      ],
    );
  }

  List<Widget> _handles(CanvasItem item, Size size, double k) {
    final measured = _sizes[item.id];
    if (measured == null) return const [];
    final placement = item.placement;
    final center = _centerOf(item, size);
    final half = Offset(
      measured.width * k * placement.scale / 2,
      measured.height * k * placement.scale / 2,
    );
    const pad = 10.0;
    final matrix = placementMatrix(placement);
    Offset at(double x, double y) =>
        center + MatrixUtils.transformPoint(matrix, Offset(x, y));
    final labels = widget.handleLabels;
    return [
      Positioned(
        left: center.dx,
        top: center.dy,
        child: IgnorePointer(
          child: FractionalTranslation(
            translation: const Offset(-0.5, -0.5),
            child: Transform(
              alignment: Alignment.center,
              transform: matrix,
              child: CustomPaint(
                size: Size(half.dx * 2 + pad * 2, half.dy * 2 + pad * 2),
                painter: _DashedFrame(stem: widget.oneHandle ? 0 : 44),
              ),
            ),
          ),
        ),
      ),
      if (widget.oneHandle)
        _Handle(
          at: at(half.dx + pad, half.dy + pad),
          icon: AppIcons.resize,
          label: labels.resize,
          onPanStart: (d) => _onHandleStart(item, d, center),
          onPanUpdate: (d) => _onResizeAndTurn(d, center),
        )
      else ...[
        _Handle(
          at: at(0, -half.dy - pad - 44),
          icon: AppIcons.refresh,
          label: labels.rotate,
          onPanStart: (d) => _onHandleStart(item, d, center),
          onPanUpdate: (d) => _onRotate(d, center),
        ),
        _Handle(
          at: at(half.dx + pad, -half.dy - pad),
          icon: AppIcons.trash,
          label: labels.remove,
          onTap: () => widget.onRemove?.call(item.id),
        ),
        // Paint is dark or light; it has no colour to choose.
        if (placement.surface.look == SurfaceLook.sticker)
          _Handle(
            at: at(-half.dx - pad, -half.dy - pad),
            icon: AppIcons.textColour,
            label: labels.textColour,
            active: widget.activeTool == StickerTool.textColour,
            onTap: () => widget.onTool?.call(item.id, StickerTool.textColour),
          ),
        _Handle(
          at: at(-half.dx - pad, half.dy + pad),
          icon: AppIcons.contrast,
          label: labels.surface,
          active: widget.activeTool == StickerTool.surface,
          onTap: () => widget.onTool?.call(item.id, StickerTool.surface),
        ),
        if (widget.layers)
          _Handle(
            // Below the corners when a narrow sticker leaves no room.
            at: at(0, half.dy + pad + (half.dx + pad < 44 ? 44 : 0)),
            icon: AppIcons.layers,
            label: labels.layer,
            active: widget.activeTool == StickerTool.layer,
            onTap: () => widget.onTool?.call(item.id, StickerTool.layer),
          ),
        _Handle(
          at: at(half.dx + pad, half.dy + pad),
          icon: AppIcons.resize,
          label: labels.resize,
          onPanStart: (d) => _onHandleStart(item, d, center),
          onPanUpdate: (d) => _onResize(d, center),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: widget.format.ratio,
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final k = size.width / canvasUnits;
          final items = _items;
          // Forget sizes of items that are gone.
          _sizes.removeWhere((id, _) => !items.any((i) => i.id == id));

          final picture = ClipRect(
            child: Stack(
              children: [
                Positioned.fill(
                  child: widget.editable
                      ? GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => widget.onSelect?.call(null),
                          child: _background(),
                        )
                      : _background(),
                ),
                for (final item in items) _positioned(item, size, k),
                if (widget.editable && _snap != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: GuidePainter(_snap!)),
                    ),
                  ),
                if (widget.foreground case final foreground?)
                  Positioned.fill(child: IgnorePointer(child: foreground)),
                if (widget.watermark)
                  Positioned(
                    right: 30 * k,
                    bottom: 26 * k,
                    child: AppLogo(
                      fontSize: 44 * k,
                      color: AppColors.neutral100,
                      fourColor: AppColors.neutral100,
                      shadows: const [
                        Shadow(color: Color(0x66000000), blurRadius: 8),
                      ],
                    ),
                  ),
              ],
            ),
          );

          final selected = widget.editable
              ? items.where((i) => i.id == widget.selected).firstOrNull
              : null;
          return Stack(
            key: _canvasKey,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: picture),
              if (selected != null) ..._handles(selected, size, k),
            ],
          );
        },
      ),
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle({
    required this.at,
    required this.icon,
    required this.label,
    this.active = false,
    this.onTap,
    this.onPanStart,
    this.onPanUpdate,
  });

  static const size = 40.0;

  final Offset at;
  final IconData icon;
  final String label;

  /// Its tool's panel is open: blue, like the design.
  final bool active;
  final VoidCallback? onTap;
  final GestureDragStartCallback? onPanStart;
  final GestureDragUpdateCallback? onPanUpdate;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: at.dx - size / 2,
      top: at.dy - size / 2,
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onPanStart: onPanStart,
          onPanUpdate: onPanUpdate,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: active ? AppColors.primary50 : AppColors.neutral100,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(color: Color(0x40000000), blurRadius: 6),
              ],
            ),
            child: Icon(
              icon,
              size: 20,
              color: active ? AppColors.neutral100 : AppColors.neutral0,
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedFrame extends CustomPainter {
  const _DashedFrame({required this.stem});

  final double stem;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.neutral100
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    const dash = 5.0;
    const gap = 4.0;
    void dashed(Offset a, Offset b) {
      final total = (b - a).distance;
      final dir = (b - a) / total;
      for (var d = 0.0; d < total; d += dash + gap) {
        canvas.drawLine(
          a + dir * d,
          a + dir * math.min(d + dash, total),
          paint,
        );
      }
    }

    final r = Offset.zero & size;
    dashed(r.topLeft, r.topRight);
    dashed(r.topRight, r.bottomRight);
    dashed(r.bottomRight, r.bottomLeft);
    dashed(r.bottomLeft, r.topLeft);
    // Stem up to the rotate handle.
    final top = Offset(size.width / 2, 0);
    canvas.drawLine(top, top - Offset(0, stem - 20), paint);
  }

  @override
  bool shouldRepaint(_DashedFrame oldDelegate) => oldDelegate.stem != stem;
}

/// Reports its child's size after layout.
class _MeasureSize extends SingleChildRenderObjectWidget {
  const _MeasureSize({required this.onSize, super.child});

  final ValueChanged<Size> onSize;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasureSize(onSize);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMeasureSize renderObject,
  ) =>
      renderObject.onSize = onSize;
}

class _RenderMeasureSize extends RenderProxyBox {
  _RenderMeasureSize(this.onSize);

  ValueChanged<Size> onSize;
  Size? _last;

  @override
  void performLayout() {
    super.performLayout();
    if (size != _last) {
      _last = size;
      final reported = size;
      WidgetsBinding.instance.addPostFrameCallback((_) => onSize(reported));
    }
  }
}
